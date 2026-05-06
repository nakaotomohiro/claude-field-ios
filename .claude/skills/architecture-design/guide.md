# アーキテクチャ設計ガイド (iOS / Swift / SwiftUI)

## 基本原則

### 1. 技術選定には理由を明記

**悪い例**:
```
- Swift
- SwiftUI
```

**良い例**:
```
- Swift 5.x
  - Apple 公式の第一級言語であり、最新の iOS API へのアクセスが最も早い
  - 値型 / 強い型システム / async/await により安全性とパフォーマンスを両立
  - SwiftLint / swift-format などの静的解析ツールが充実

- SwiftUI (iOS 16+)
  - 宣言的 UI により、状態と UI の整合性が取れた実装ができる
  - プレビューによる高速な反復(Hot Reload に近い体験)
  - Apple の最新コンポーネント(`NavigationStack`, `Charts` など)を素早く利用できる
  - 例外: 既存 UIKit 資産との接続が必要な箇所は `UIViewRepresentable` などで段階移行

- Swift Package Manager
  - Xcode と統合され、追加ツールが不要
  - Package.swift をコードで管理でき、CI 上のキャッシュが安定
  - CocoaPods と比べて Build Phase への副作用が少ない
```

### 2. レイヤー分離の原則

各レイヤーの責務を明確にし、依存関係を一方向に保ちます。

```
View → ViewModel → Service → Repository → DataSource (OK)
ViewModel ← Service                                   (NG)
View → Repository                                     (NG)
```

### 3. 測定可能な要件

すべてのパフォーマンス要件は **測定可能な数値**で記述します(機種・OS バージョン・測定方法を併記)。

## レイヤー設計の詳細

### View (SwiftUI)

```swift
struct TaskListView: View {
    @StateObject private var viewModel: TaskListViewModel

    var body: some View {
        List {
            ForEach(viewModel.tasks) { task in
                TaskRow(task: task)
            }
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }
}

// ❌ 悪い例: View の中でリポジトリを直接叩く
struct BadTaskListView: View {
    @State private var tasks: [Task] = []

    var body: some View {
        List(tasks) { Text($0.title) }
            .task {
                tasks = try! await TaskRepository().findAll()  // ❌
            }
    }
}
```

### ViewModel

```swift
@MainActor
final class TaskListViewModel: ObservableObject {
    @Published private(set) var tasks: [Task] = []
    @Published var errorMessage: String?

    private let service: TaskServiceProtocol

    init(service: TaskServiceProtocol) {
        self.service = service
    }

    func load() async {
        do {
            tasks = try await service.fetchAll()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "エラーが発生しました"
        }
    }
}
```

ポイント:
- `@MainActor` を付け、UI 更新は常にメインスレッドで行う
- `protocol` を介して Service を注入し、テスト可能性を確保
- `@Published` で公開する状態は最小限に

### Service / UseCase

```swift
protocol TaskServiceProtocol {
    func fetchAll() async throws -> [Task]
    func create(_ data: CreateTaskData) async throws -> Task
}

struct TaskService: TaskServiceProtocol {
    let repository: TaskRepositoryProtocol

    func fetchAll() async throws -> [Task] {
        try await repository.findAll()
    }

    func create(_ data: CreateTaskData) async throws -> Task {
        try TaskValidator.validate(data)
        var task = Task(data: data)
        task.estimatedPriority = PriorityEstimator().estimate(task)
        return try await repository.save(task)
    }
}
```

### Repository

```swift
protocol TaskRepositoryProtocol {
    func findAll() async throws -> [Task]
    func findById(_ id: UUID) async throws -> Task?
    func save(_ task: Task) async throws -> Task
    func delete(id: UUID) async throws
}

struct TaskRepository: TaskRepositoryProtocol {
    let local: TaskLocalDataSource
    let remote: TaskRemoteDataSource

    func findAll() async throws -> [Task] {
        do {
            let remote = try await remote.fetchAll()
            try await local.replaceAll(remote)
            return remote
        } catch {
            return try await local.fetchAll()  // オフラインフォールバック
        }
    }
}
```

## SwiftUI の状態管理選択

| 種類 | 用途 | 例 |
|------|------|----|
| `@State` | View 内のローカル状態 | フォーム入力、トグル状態 |
| `@Binding` | 親から子へ状態を渡す | `Toggle` の `isOn` |
| `@StateObject` / `@Observable` | 画面の ViewModel | 一覧のロード状態 |
| `@ObservedObject` | 親から渡された ViewModel | 子 View での再利用 |
| `@EnvironmentObject` / `@Environment` | アプリ全体の共有状態 | 認証情報、テーマ |

iOS 17+ では `@Observable` マクロを優先すると更新粒度が細かくなり、再描画範囲を狭めやすいです。

## 並行処理の方針

### 基本: Structured Concurrency

```swift
// ✅ 並列取得は async let / TaskGroup
func loadHome() async throws -> HomeViewState {
    async let banners = bannerService.fetch()
    async let tasks = taskService.fetchAll()
    return try await HomeViewState(banners: banners, tasks: tasks)
}
```

### MainActor の使い分け

```swift
@MainActor
final class TaskListViewModel: ObservableObject { /* ... */ }

// ロジック層は actor / struct で OK。UI に触らない処理を MainActor で動かさない
struct PriorityEstimator { ... }
```

### キャンセルの管理

```swift
final class SearchViewModel: ObservableObject {
    @Published var results: [Item] = []
    private var task: Task<Void, Never>?

    func search(query: String) {
        task?.cancel()
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let items = try await api.search(query)
                if !Task.isCancelled {
                    await MainActor.run { self.results = items }
                }
            } catch is CancellationError { /* 無視 */ }
            catch { /* エラー表示 */ }
        }
    }
}
```

## パフォーマンス要件の設定

### 具体的な数値目標

```
コールドスタート: 2 秒以内 (iPhone 12 / iOS 17)
└─ 測定方法: Instruments の App Launch テンプレート
└─ 計測条件: バッテリー残量 50% 以上、低電力モード OFF

主要画面の初回描画: API 取得後 200ms 以内
└─ 測定方法: Signpost で API 完了 → onAppear → body 評価終了までを計測

スクロール: 1,000 件のリストで 60fps 維持
└─ 測定方法: Instruments の Animation Hitches テンプレート
```

## セキュリティ設計

### データ保護の3原則

1. **機密情報は Keychain に**

```swift
import Security

func saveAccessToken(_ token: String) throws {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrAccount as String: "auth.access_token",
        kSecValueData as String: Data(token.utf8),
    ]
    SecItemDelete(query as CFDictionary)
    let status = SecItemAdd(query as CFDictionary, nil)
    guard status == errSecSuccess else { throw KeychainError(status: status) }
}
```

2. **入力検証は Service 層**

```swift
enum TaskValidator {
    static func validate(_ data: CreateTaskData) throws {
        guard !data.title.isEmpty else {
            throw ValidationError(field: "title", message: "タイトルは必須です")
        }
        guard data.title.count <= 200 else {
            throw ValidationError(field: "title", message: "タイトルは200文字以内です")
        }
    }
}
```

3. **ATS は緩めない**

```xml
<!-- Info.plist に NSAllowsArbitraryLoads を追加しない -->
```

## スケーラビリティ設計

### データ増加への対応

```swift
// ページネーションの例
struct TaskListPage {
    let items: [Task]
    let nextCursor: String?
}

protocol TaskRepositoryProtocol {
    func fetchPage(cursor: String?, limit: Int) async throws -> TaskListPage
}
```

### Feature ごとのモジュール分離(規模に応じて)

```
src/
├── App/                            # @main の Xcode App ターゲット
│   └── MyAppApp.swift
└── Packages/                       # ローカル Swift Package(必要なら)
    ├── CoreDomain/
    ├── CoreData/
    ├── FeatureTaskList/
    └── FeatureSettings/
```

## 依存関係管理

### Swift Package Manager の管理方針

```swift
// Package.swift (ローカル package を使う場合)
let package = Package(
    name: "FeatureTaskList",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "FeatureTaskList", targets: ["FeatureTaskList"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-collections", from: "1.0.0"),
        .package(path: "../CoreDomain"),
    ],
    targets: [
        .target(
            name: "FeatureTaskList",
            dependencies: [
                "CoreDomain",
                .product(name: "Collections", package: "swift-collections"),
            ]
        ),
        .testTarget(name: "FeatureTaskListTests", dependencies: ["FeatureTaskList"]),
    ]
)
```

**方針**:
- 安定版は `from: "x.y.0"` で minor 以下を許可
- 破壊的変更のリスクが高い依存は `exact:` で固定
- ローカル package は `path:` 指定で参照

## チェックリスト

- [ ] すべての技術選定に理由が記載されている
- [ ] レイヤードアーキテクチャ(View/ViewModel/Service/Repository)が明確に定義されている
- [ ] SwiftUI の状態管理(`@State` / `@StateObject` / `@Observable` ...)の使い分けが定義されている
- [ ] 並行処理(async/await / `@MainActor` / Task キャンセル)の方針がある
- [ ] パフォーマンス要件が **測定可能** である
- [ ] セキュリティ(Keychain / ATS / 入力検証)が記載されている
- [ ] アクセシビリティ・ローカライゼーション・ダークモードの方針がある
- [ ] バックアップ / マイグレーション戦略が定義されている
- [ ] 依存関係管理(SPM)のポリシーが明確である
- [ ] テスト戦略(XCTest / XCUITest / カバレッジ目標)が定義されている
- [ ] ビルド構成 / 配信(TestFlight / App Store)の方針が記載されている
