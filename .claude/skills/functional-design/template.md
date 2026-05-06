# 機能設計書 (Functional Design Document)

## システム構成図

```mermaid
graph TB
    User[ユーザー]
    View[View レイヤー (SwiftUI)]
    ViewModel[ViewModel レイヤー]
    Service[Service / UseCase レイヤー]
    Repository[Repository レイヤー]
    Local[(ローカル永続化<br/>SwiftData / Core Data / UserDefaults / Keychain)]
    Remote[外部API]

    User --> View
    View --> ViewModel
    ViewModel --> Service
    Service --> Repository
    Repository --> Local
    Repository --> Remote
```

## 技術スタック

| 分類 | 技術 | 選定理由 |
|------|------|----------|
| 言語 | Swift [version] | [理由] |
| UIフレームワーク | SwiftUI / UIKit | [理由] |
| 並行処理 | async/await + Structured Concurrency | [理由] |
| 状態管理 | `@Observable` / `ObservableObject` / TCA など | [理由] |
| 永続化 | SwiftData / Core Data / Realm / UserDefaults / Keychain | [理由] |
| ネットワーク | URLSession + async/await / Alamofire | [理由] |
| 依存管理 | Swift Package Manager | [理由] |

## データモデル定義

### エンティティ: [エンティティ名]

```swift
struct [EntityName]: Identifiable, Codable, Hashable {
    let id: UUID
    var [field1]: [Type]        // [説明]
    var [field2]: [Type]?       // [説明・任意項目]
    let createdAt: Date         // 作成日時
    var updatedAt: Date         // 更新日時
}
```

**制約**:
- [制約1]
- [制約2]

### 列挙型・状態定義

```swift
enum [StatusName]: String, Codable, CaseIterable {
    case state1
    case state2
    case state3
}
```

### ER図(複数エンティティがある場合)

```mermaid
erDiagram
    ENTITY1 ||--o{ ENTITY2 : has
    ENTITY1 {
        UUID id PK
        string field1
        Date createdAt
    }
    ENTITY2 {
        UUID id PK
        UUID entity1Id FK
        string field1
    }
```

## 画面設計

### 画面一覧

| 画面名 | ファイル名 | 主な役割 | 状態 |
|--------|-----------|----------|------|
| [画面1] | `[Screen1View].swift` | [役割] | [ViewModel] |
| [画面2] | `[Screen2View].swift` | [役割] | [ViewModel] |

### 画面遷移図

```mermaid
stateDiagram-v2
    [*] --> Splash
    Splash --> Home
    Home --> Detail: アイテム選択
    Detail --> Edit: 編集ボタン
    Edit --> Detail: 保存
    Home --> Settings: 設定タブ
    Settings --> [*]: ログアウト
```

### 画面詳細: [画面名]

**ファイル**: `src/MyApp/Features/[Feature]/[Screen]View.swift`

**役割**: [説明]

**主要な要素**:
- [UI要素1]
- [UI要素2]

**状態**:
- `@State`: [ローカル状態]
- `@Binding`: [親から渡される状態]
- `@StateObject` / `@Observable`: [ViewModel]

**ユーザー操作と処理**:
| 操作 | 処理 |
|------|------|
| [操作1] | [処理] |
| [操作2] | [処理] |

## コンポーネント設計

### View レイヤー

**責務**: ユーザー入力の受付、状態の表示
**禁止**: ビジネスロジック、データ永続化への直接アクセス

```swift
struct TaskListView: View {
    @StateObject private var viewModel: TaskListViewModel

    var body: some View {
        List(viewModel.tasks) { task in
            TaskRow(task: task)
        }
        .task { await viewModel.load() }
    }
}
```

### ViewModel レイヤー

**責務**: View の状態を保持し、ユースケースを呼び出してその結果を View に提示する
**禁止**: SwiftUI への依存(`View` を import しない)、Repository の直接利用(基本的には Service 経由)

```swift
@MainActor
final class TaskListViewModel: ObservableObject {
    @Published private(set) var tasks: [Task] = []
    @Published var errorMessage: String?

    private let taskService: TaskServiceProtocol

    init(taskService: TaskServiceProtocol) {
        self.taskService = taskService
    }

    func load() async {
        do {
            tasks = try await taskService.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
```

### Service / UseCase レイヤー

**責務**: ビジネスロジックの実装、複数の Repository の調整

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
        // バリデーション
        try TaskValidator.validate(data)
        return try await repository.save(.init(data: data))
    }
}
```

### Repository レイヤー

**責務**: データソース(ローカル DB / API)との入出力
**禁止**: ビジネスルールの実装

```swift
protocol TaskRepositoryProtocol {
    func findAll() async throws -> [Task]
    func save(_ task: Task) async throws -> Task
    func delete(id: UUID) async throws
}
```

## ユースケース図

### [ユースケース1]: タスクを追加する

```mermaid
sequenceDiagram
    participant User
    participant View
    participant ViewModel
    participant Service
    participant Repository

    User->>View: 「追加」ボタンタップ
    View->>ViewModel: addTask(data)
    ViewModel->>Service: create(data)
    Service->>Service: バリデーション
    Service->>Repository: save(task)
    Repository-->>Service: 保存済みタスク
    Service-->>ViewModel: タスク
    ViewModel-->>View: 状態更新
    View-->>User: リスト再描画
```

**フロー説明**:
1. [ステップ1]
2. [ステップ2]
3. [ステップ3]

## API設計(該当する場合)

### [エンドポイント1]

```
POST /api/[resource]
```

**リクエスト**:
```json
{
  "[field]": "[value]"
}
```

**Swift 側のリクエスト型**:
```swift
struct CreateResourceRequest: Encodable {
    let field: String
}
```

**レスポンス**:
```json
{
  "id": "uuid",
  "[field]": "[value]"
}
```

**Swift 側のレスポンス型**:
```swift
struct ResourceResponse: Decodable {
    let id: UUID
    let field: String
}
```

**エラーレスポンス**:
- 400 Bad Request: [条件]
- 401 Unauthorized: [条件]
- 404 Not Found: [条件]
- 500 Internal Server Error: [条件]

## アルゴリズム設計（該当する場合）

### [アルゴリズム名]

**目的**: [説明]

**計算ロジック**:

#### ステップ1: [ステップ名]
- [詳細説明]
- 計算式: `[式]`

#### ステップ2: [ステップ名]
- [詳細説明]
- 計算式: `[式]`

#### ステップ3: 総合スコア計算
- 加重平均: `総合スコア = (ステップ1 × 重み1) + (ステップ2 × 重み2)`

**実装例**:
```swift
struct [AlgorithmName] {
    func calculate(_ params: [Type]) -> [ReturnType] {
        let score1 = step1(params)
        let score2 = step2(params)
        let total = score1 * weight1 + score2 * weight2

        if total >= threshold1 { return .level1 }
        if total >= threshold2 { return .level2 }
        return .level3
    }
}
```

## UI設計

### デザイントークン
- カラー: Asset Catalog の `Color Set` で管理(Light / Dark)
- フォント: Dynamic Type 対応(`Font.body` / `.title` などを基本とする)
- 余白: 4 / 8 / 16 / 24 の倍数を基本に統一

### 主要コンポーネント
- リスト行 (`TaskRow`)
- 空状態表示 (`EmptyStateView`)
- ローディング (`ProgressView`)
- エラー表示 (`ErrorBannerView`)

### アクセシビリティ
- VoiceOver: 各 UI に `accessibilityLabel` / `accessibilityHint` を付与
- Dynamic Type: 最大の文字サイズでもレイアウト崩れがないこと
- カラーコントラスト: WCAG AA 相当(4.5:1)を目安

## ファイル構造（該当する場合）

```
src/MyApp/
├── Features/
│   └── [Feature]/
│       ├── [Feature]View.swift
│       ├── [Feature]ViewModel.swift
│       └── Components/
├── Core/
│   ├── Services/
│   ├── Repositories/
│   └── Models/
└── Resources/
    └── Assets.xcassets/
```

## パフォーマンス最適化

- [最適化1]: [説明]
- [最適化2]: [説明]

## セキュリティ考慮事項

- [考慮事項1]: [対策]
- [考慮事項2]: [対策]

## エラーハンドリング

### エラーの分類

| エラー種別 | Swift 型 | 処理 | ユーザーへの表示 |
|-----------|----------|------|-----------------|
| バリデーション | `ValidationError` | 該当フィールドにフィードバック | "[項目]を入力してください" |
| ネットワーク | `NetworkError` | リトライ可能な場合は再試行ボタン | "通信エラーが発生しました" |
| 永続化 | `StorageError` | ログ送信し復旧フローへ | "データの保存に失敗しました" |

## テスト戦略

### ユニットテスト (XCTest)
- ViewModel
- Service / UseCase
- Repository(モック化された下位依存)
- ドメインロジック / アルゴリズム

### スナップショットテスト(任意)
- 主要 SwiftUI View の描画結果

### UI テスト (XCTest UI Testing)
- 主要なユーザーシナリオ(ログイン → メイン画面 → 操作 → ログアウト など)
