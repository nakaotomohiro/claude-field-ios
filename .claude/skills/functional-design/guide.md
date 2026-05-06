# 機能設計書作成ガイド (iOS / Swift / SwiftUI)

このガイドは、プロダクト要求定義書(PRD)に基づいて iOS アプリの機能設計書を作成するための実践的な指針を提供します。

## 機能設計書の目的

機能設計書は、PRDで定義された「何を作るか」を「どう実現するか」に落とし込むドキュメントです。

**主な内容**:
- システム構成図(View / ViewModel / Service / Repository などのレイヤー)
- データモデル(Swift `struct` / `enum`)
- 画面遷移図
- 主要画面の役割と状態
- ユースケース(シーケンス図)
- アルゴリズム設計(該当する場合)
- エラーハンドリング

## 作成の基本フロー

### ステップ1: PRDの確認

機能設計書を作成する前に、必ずPRDを確認します。

```
Claude CodeにPRDから機能設計書を作成してもらう際のプロンプト例:

PRDの内容に基づいて機能設計書を作成してください。
特に優先度P0(MVP)の機能に焦点を当ててください。
```

### ステップ2: システム構成図の作成

#### Mermaid記法の使用

iOS アプリでは、概ね以下のレイヤー構成を基本とします(MVVM + Repository ベース)。

```mermaid
graph TB
    User[ユーザー]
    View[View レイヤー (SwiftUI)]
    ViewModel[ViewModel]
    Service[Service / UseCase]
    Repository[Repository]
    Local[(Local: SwiftData / Core Data / UserDefaults / Keychain)]
    Remote[Remote API]

    User --> View
    View --> ViewModel
    ViewModel --> Service
    Service --> Repository
    Repository --> Local
    Repository --> Remote
```

### ステップ3: データモデル定義

#### Swift 型定義で明確に

データモデルは Swift の `struct` / `enum` で定義します。

**基本的な Task 型の例**:
```swift
struct Task: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String                    // 1-200 文字
    var description: String?             // オプション、Markdown 形式
    var status: TaskStatus
    var priority: TaskPriority
    var dueDate: Date?
    let createdAt: Date
    var updatedAt: Date
}

enum TaskStatus: String, Codable, CaseIterable {
    case todo
    case inProgress
    case completed
}

enum TaskPriority: String, Codable, CaseIterable {
    case high, medium, low
}
```

**重要なポイント**:
- 値型(`struct`)を基本とし、共有が必要な場合のみ `class` / `actor` を検討
- `Codable` / `Identifiable` / `Hashable` を必要に応じて適用
- 制約(文字数・形式など)はバリデーション層に集約し、コメントで明示
- オプションフィールドは `?` を付ける

### ステップ4: 画面遷移とコンポーネント設計

#### 画面遷移図(Mermaid)

```mermaid
stateDiagram-v2
    [*] --> Splash
    Splash --> Login: 未ログイン
    Splash --> Home: ログイン済み
    Login --> Home: 認証成功
    Home --> Detail: タスク選択
    Detail --> Edit: 編集
    Edit --> Detail: 保存
```

#### 各レイヤーの責務

**View (SwiftUI)**

責務: ユーザー入力の受付、状態の表示
禁止: ビジネスロジック、データ永続化への直接アクセス

```swift
struct TaskListView: View {
    @StateObject private var viewModel: TaskListViewModel

    var body: some View {
        List(viewModel.tasks) { task in
            TaskRow(task: task)
        }
        .task { await viewModel.load() }
        .alert("エラー", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
}
```

**ViewModel**

責務: View の状態を保持し、ユースケースを呼び出して View に提示する
禁止: SwiftUI への依存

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
            errorMessage = error.localizedDescription
        }
    }
}
```

**Service / UseCase**

責務: ビジネスロジックの実装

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

**Repository**

責務: データソース(API / ローカル DB)の入出力

```swift
protocol TaskRepositoryProtocol {
    func findAll() async throws -> [Task]
    func findById(_ id: UUID) async throws -> Task?
    func save(_ task: Task) async throws -> Task
    func delete(id: UUID) async throws
}
```

### ステップ5: アルゴリズム設計（該当する場合）

複雑なロジック(例: 優先度自動推定)は詳細に設計します。

#### 優先度自動推定アルゴリズムの例

**目的**: タスクの期限・作成日時・ステータスから優先度を自動推定

##### ステップ1: 期限スコア計算（0-100点）
```
- 期限超過: 100 点
- 期限まで 0-3 日: 90 点
- 期限まで 4-7 日: 70 点
- 期限まで 8-14 日: 50 点
- 期限まで 14 日以上: 30 点
- 期限設定なし: 20 点
```

```swift
func deadlineScore(dueDate: Date?) -> Int {
    guard let dueDate else { return 20 }
    let days = Calendar.current.dateComponents([.day], from: .now, to: dueDate).day ?? 0
    if days < 0 { return 100 }
    if days <= 3 { return 90 }
    if days <= 7 { return 70 }
    if days <= 14 { return 50 }
    return 30
}
```

##### ステップ2: ステータススコア計算
```
- inProgress: 100 / todo: 50 / completed: 0
```

```swift
func statusScore(_ status: TaskStatus) -> Int {
    switch status {
    case .inProgress: 100
    case .todo: 50
    case .completed: 0
    }
}
```

##### ステップ3: 総合スコア計算と分類
```
総合 = 期限 × 0.5 + 経過日数 × 0.2 + ステータス × 0.3
```

```swift
struct PriorityEstimator {
    func estimate(_ task: Task) -> TaskPriority {
        let total = Double(deadlineScore(dueDate: task.dueDate)) * 0.5
                  + Double(ageScore(createdAt: task.createdAt)) * 0.2
                  + Double(statusScore(task.status)) * 0.3
        if total >= 70 { return .high }
        if total >= 40 { return .medium }
        return .low
    }
}
```

### ステップ6: ユースケース図

主要なユースケースをシーケンス図で表現します。

```mermaid
sequenceDiagram
    participant User
    participant View
    participant VM as ViewModel
    participant Svc as Service
    participant Repo as Repository

    User->>View: 「追加」タップ
    View->>VM: addTask(data)
    VM->>Svc: create(data)
    Svc->>Svc: バリデーション
    Svc->>Repo: save(task)
    Repo-->>Svc: 保存済みタスク
    Svc-->>VM: タスク
    VM-->>View: 状態更新
    View-->>User: リスト再描画
```

### ステップ7: UI 設計

#### SwiftUI コンポーネント設計の指針

- 1 画面 = 1 View ファイル
- 共通要素は `Components/` に切り出し、引数で柔軟性を確保する
- Preview を必ず用意する(`#Preview { ... }`)
- ダークモード / Dynamic Type / VoiceOver の動作確認を Preview で行う

```swift
struct TaskRow: View {
    let task: Task

    var body: some View {
        HStack {
            Image(systemName: task.status == .completed ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(task.priority.tintColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(task.title).font(.body)
                if let due = task.dueDate {
                    Text(due, style: .date).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(task.title), 優先度 \(task.priority.label)"))
    }
}
```

### ステップ8: ローカル永続化の選択

| 用途 | 推奨ストレージ | 理由 |
|------|---------------|------|
| 大量・関連を持つレコード | SwiftData / Core Data | クエリ・マイグレーション・同期に強い |
| シンプルな KV(設定値など) | UserDefaults | 軽量・標準 |
| 機密情報(トークン・パスワード) | Keychain | セキュア |
| ファイル(画像・添付) | FileManager + Documents/Caches | サイズ管理が必要 |

### ステップ9: エラーハンドリング

エラーの種類と処理方法を定義します。

| エラー種別 | Swift 型 | 処理 | ユーザーへの表示 |
|-----------|----------|------|-----------------|
| 入力検証 | `ValidationError` | 該当フィールドへフィードバック | "タイトルは1-200文字で入力してください" |
| ネットワーク | `NetworkError` | リトライ可能なら再試行 | "通信エラーが発生しました" |
| 永続化 | `StorageError` | ログ送信、リカバリ | "データの保存に失敗しました" |
| 認可 | `AuthorizationError` | ログイン画面へ誘導 | "再度ログインしてください" |

```swift
enum TaskError: LocalizedError {
    case validation(field: String, message: String)
    case notFound(id: UUID)
    case storage(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .validation(_, let message): message
        case .notFound: "タスクが見つかりません"
        case .storage: "データの保存に失敗しました"
        }
    }
}
```

## 機能設計書のレビュー

### レビュー観点

```
この機能設計書を評価してください:

1. PRDの要件を満たしているか
2. データモデル(Swift 型)は具体的か
3. View / ViewModel / Service / Repository の責務は明確か
4. SwiftUI の状態管理(`@State` / `@StateObject` / `@Observable`)が適切か
5. 並行処理(async/await / `@MainActor`)が考慮されているか
6. エラーハンドリングが網羅されているか
7. アクセシビリティ・ローカライゼーションへの配慮があるか
```

## まとめ

機能設計書作成の成功のポイント:

1. **PRDとの整合性**
2. **Mermaid 記法の活用**(構成図・遷移図・シーケンス図)
3. **Swift 型定義による厳密なデータモデル**
4. **レイヤー分離**(View / ViewModel / Service / Repository)
5. **SwiftUI と並行処理を踏まえた状態管理**
6. **アクセシビリティ・ローカライゼーション・ダークモードの考慮**
