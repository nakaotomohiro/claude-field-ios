# 実装ガイド (Implementation Guide / Swift / iOS)

## Swift コーディング規約

### 型の選択

**`struct` を基本に**:
```swift
// ✅ 良い例: 値型
struct Task: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
}

// 必要なときだけ class / actor を使う
final class TaskListViewModel: ObservableObject { ... }   // 状態を共有する ViewModel
actor TaskCache { ... }                                    // データ競合を防ぎたい
```

**`final` をデフォルトに**:
```swift
// ✅ 継承を意図しない class は final に
final class TaskListViewModel: ObservableObject { ... }
```

### 型注釈

```swift
// ✅ 公開 API は型を明示
func calculateTotal(prices: [Decimal]) -> Decimal {
    prices.reduce(0, +)
}

// ✅ ローカル変数は推論を活かしてもよい
let total = prices.reduce(0, +)

// ❌ 公開関数で戻り値の型を省略しない
public func makeService() {            // ❌ どの型が返るか曖昧
    TaskService(repository: ...)
}
```

### `protocol` と `struct` / `class` の使い分け

```swift
// プロトコル: 抽象化
protocol TaskRepositoryProtocol {
    func findAll() async throws -> [Task]
}

// ジェネリクスで具象に依存しないユースケース
struct TaskService<Repo: TaskRepositoryProtocol> {
    let repository: Repo
}

// 値型 + プロトコルでテスト容易性を確保
struct TaskRepository: TaskRepositoryProtocol { ... }
```

### 命名規則

**変数・関数**:
```swift
// 変数: lowerCamelCase、名詞
let userName = "John"
var taskList: [Task] = []
let isCompleted = true

// 関数: lowerCamelCase、動詞で始める
func fetchUserData() async throws -> User { ... }
func validateEmail(_ email: String) throws { ... }

// Boolean: is / has / should / can で始める
let isValid = true
let hasPermission = false
let shouldRetry = true
```

**型**:
```swift
struct Task { ... }
final class TaskService { ... }
enum TaskStatus { case todo, inProgress, completed }
protocol TaskRepository { ... }   // I 接頭辞や Protocol 接尾辞は必須ではない
```

**定数**:
```swift
// Swift では UPPER_SNAKE_CASE は使わない。lowerCamelCase で `let`
private let maxRetryCount = 3
private let apiBaseURL = URL(string: "https://api.example.com")!

// 名前空間化したい場合は enum を使う
enum AppConstants {
    static let maxRetryCount = 3
    static let apiBaseURL = URL(string: "https://api.example.com")!
}
```

**ファイル名**:
```
// 主要型と同じ名前で保存
TaskService.swift          // struct TaskService
TaskListView.swift         // struct TaskListView: View
TaskRepositoryImpl.swift   // struct TaskRepositoryImpl: TaskRepositoryProtocol
```

### 関数設計

**単一責務**:
```swift
// ✅ 良い例
func calculateTotal(items: [CartItem]) -> Decimal {
    items.reduce(0) { $0 + $1.price * Decimal($1.quantity) }
}

func formatPrice(_ amount: Decimal) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = "JPY"
    return formatter.string(from: amount as NSNumber) ?? "\(amount)"
}

// ❌ 悪い例: 複数責務
func calculateAndFormatPrice(items: [CartItem]) -> String { ... }
```

**関数の長さ**:
- 目標: 30 行以内
- 推奨: 60 行以内
- 100 行以上: リファクタリング検討

**パラメータの数**:
```swift
// ✅ 良い例: オプションは引数ラベル + デフォルト値、または専用型でまとめる
struct CreateTaskOptions {
    var title: String
    var description: String?
    var priority: TaskPriority = .medium
    var dueDate: Date?
}

func createTask(_ options: CreateTaskOptions) -> Task { ... }
```

### エラーハンドリング

**カスタムエラー**:
```swift
struct ValidationError: LocalizedError {
    let field: String
    let message: String

    var errorDescription: String? { message }
}

enum TaskError: LocalizedError {
    case notFound(id: UUID)
    case storage(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .notFound: "タスクが見つかりません"
        case .storage: "データの保存に失敗しました"
        }
    }
}
```

**エラーハンドリングパターン**:
```swift
// ✅ 良い例
func getTask(id: UUID) async throws -> Task {
    do {
        guard let task = try await repository.findById(id) else {
            throw TaskError.notFound(id: id)
        }
        return task
    } catch let error as TaskError {
        throw error
    } catch {
        throw TaskError.storage(underlying: error)
    }
}

// ❌ 悪い例: try? でエラーを握り潰す
func getTask(id: UUID) async -> Task? {
    try? await repository.findById(id)
}
```

**エラーメッセージ**:
```swift
// ✅ 具体的かつユーザー向けの文言
throw ValidationError(field: "title", message: "タイトルは1-200文字で入力してください")

// ❌ 役に立たない汎用メッセージ
throw NSError(domain: "App", code: -1)
```

### 並行処理

**async/await の活用**:
```swift
// ✅ 良い例
func fetchUserTasks(userId: UUID) async throws -> [Task] {
    let user = try await userRepository.findById(userId)
    return try await taskRepository.findByUser(user.id)
}

// ❌ 悪い例: 完了ハンドラ地獄
func fetchUserTasks(userId: UUID, completion: @escaping (Result<[Task], Error>) -> Void) {
    userRepository.findById(userId) { result in
        switch result {
        case .success(let user):
            taskRepository.findByUser(user.id) { ... }
        case .failure(let e): completion(.failure(e))
        }
    }
}
```

**並列実行**:
```swift
// ✅ async let で並列
func loadHome() async throws -> Home {
    async let banners = bannerService.fetch()
    async let tasks = taskService.fetchAll()
    return try await Home(banners: banners, tasks: tasks)
}

// ✅ TaskGroup で動的並列
func fetchAll(ids: [UUID]) async throws -> [User] {
    try await withThrowingTaskGroup(of: User.self) { group in
        for id in ids { group.addTask { try await userRepository.findById(id) } }
        var users: [User] = []
        for try await user in group { users.append(user) }
        return users
    }
}
```

**`@MainActor` の使い分け**:
```swift
// UI に触れるクラスは MainActor で固定する
@MainActor
final class TaskListViewModel: ObservableObject {
    @Published private(set) var tasks: [Task] = []

    func load() async {
        // ロジック層は actor / non-isolated なまま並列でも OK
        tasks = (try? await service.fetchAll()) ?? []
    }
}
```

**強参照循環(retain cycle)に注意**:
```swift
// ❌ Task が self を強参照し、ViewModel が解放されない
class BadVM {
    var task: Task<Void, Never>?
    func start() {
        task = Task {
            for await _ in service.updates { self.update() }
        }
    }
}

// ✅ [weak self] を使う
final class GoodVM {
    private var task: Task<Void, Never>?
    func start() {
        task = Task { [weak self] in
            for await update in service.updates {
                guard let self else { return }
                await self.apply(update)
            }
        }
    }
    deinit { task?.cancel() }
}
```

## SwiftUI の書き方

### View の単純さを保つ

```swift
// ✅ 良い例: View は表示に専念
struct TaskRow: View {
    let task: Task

    var body: some View {
        HStack {
            statusIcon
            VStack(alignment: .leading) {
                Text(task.title)
                if let due = task.dueDate {
                    Text(due, style: .date).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private var statusIcon: some View {
        Image(systemName: task.status == .completed ? "checkmark.circle.fill" : "circle")
            .foregroundStyle(task.priority.tintColor)
    }
}
```

### 状態の置き場所

```swift
// 親が状態を持ち、子は表示だけ
struct ParentView: View {
    @StateObject private var viewModel = ParentViewModel()

    var body: some View {
        ChildView(items: viewModel.items, onTap: viewModel.handleTap)
    }
}

struct ChildView: View {
    let items: [Item]
    let onTap: (Item) -> Void

    var body: some View {
        List(items) { item in
            Button(item.title) { onTap(item) }
        }
    }
}
```

### Preview を必ず用意

```swift
struct TaskRow: View {
    let task: Task
    var body: some View { ... }
}

#Preview("通常") {
    TaskRow(task: .stub)
}

#Preview("ダークモード") {
    TaskRow(task: .stub).preferredColorScheme(.dark)
}

#Preview("Dynamic Type 最大") {
    TaskRow(task: .stub).environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
}
```

## コメント規約

### ドキュメンテーションコメント

```swift
/// タスクを作成する
///
/// - Parameter data: 作成するタスクのデータ
/// - Returns: 作成されたタスク
/// - Throws: `ValidationError` データが不正な場合 / `TaskError.storage` 永続化失敗
///
/// ```swift
/// let task = try await service.create(.init(title: "新しいタスク", priority: .high))
/// ```
func create(_ data: CreateTaskData) async throws -> Task { ... }
```

### インラインコメント

```swift
// ✅ 理由を説明
// SwiftUI の更新サイクル外で値を確定させるため Transaction を抑制
withTransaction(.init(animation: nil)) {
    self.flag = true
}

// ✅ 複雑なロジックの意図を説明
// Kadane のアルゴリズムで最大連続部分和を計算 (O(n))
var maxSoFar = arr[0]
var maxEndingHere = arr[0]

// ✅ TODO / FIXME を活用
// TODO: 同期キューを追加して書き込み競合を防ぐ (Issue #123)
// FIXME: 大量データでパフォーマンスが悪化する (Issue #456)
```

## セキュリティ

### 入力検証

```swift
// ✅ 良い例
enum EmailValidator {
    static func validate(_ email: String) throws {
        guard !email.isEmpty else {
            throw ValidationError(field: "email", message: "メールアドレスは必須です")
        }
        let pattern = #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#
        guard email.range(of: pattern, options: .regularExpression) != nil else {
            throw ValidationError(field: "email", message: "メールアドレスの形式が不正です")
        }
        guard email.count <= 254 else {
            throw ValidationError(field: "email", message: "メールアドレスが長すぎます")
        }
    }
}
```

### 機密情報の管理

```swift
// ✅ 良い例: Keychain に保存
import Security

struct KeychainStore {
    func save(_ value: String, for account: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: Data(value.utf8),
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError(status: status)
        }
    }
}

// ❌ 悪い例: ハードコード
let apiKey = "sk-1234567890abcdef"   // 絶対禁止
```

## パフォーマンス

### データ構造の選択

```swift
// ✅ 良い例: ID でルックアップするなら Dictionary
let taskById = Dictionary(uniqueKeysWithValues: tasks.map { ($0.id, $0) })
let task = taskById[id]   // O(1)

// ❌ 悪い例: O(n) 検索
let task = tasks.first(where: { $0.id == id })
```

### 不要な再描画を避ける

```swift
// ❌ 悪い例: 親の状態を全部渡し、index で参照
struct BadRow: View {
    @ObservedObject var vm: TaskListViewModel
    let index: Int
    var body: some View { Text(vm.tasks[index].title) }
}

// ✅ 良い例: 必要な値だけを渡す
struct GoodRow: View {
    let task: Task
    var body: some View { Text(task.title) }
}
```

### メインスレッドを止めない

```swift
// ✅ 良い例
func processLargeData(_ items: [Item]) async -> [Result] {
    await Task.detached(priority: .userInitiated) {
        items.map(self.transform)   // CPU 負荷の高い処理
    }.value
}

// ❌ 悪い例: メインスレッドで重い処理
@MainActor
func processOnMain(_ items: [Item]) -> [Result] {
    items.map(transform)   // 描画がカクつく
}
```

## テストコード

### Given-When-Then パターン

```swift
final class TaskServiceTests: XCTestCase {
    func test_create_validData_returnsTask() async throws {
        // Given
        let repository = TaskRepositoryMock()
        let service = TaskService(repository: repository)
        let data = CreateTaskData(title: "テストタスク", description: "テスト")

        // When
        let result = try await service.create(data)

        // Then
        XCTAssertEqual(result.title, "テストタスク")
        XCTAssertEqual(result.description, "テスト")
        XCTAssertEqual(repository.savedTasks.count, 1)
    }

    func test_create_emptyTitle_throwsValidation() async {
        // Given
        let service = TaskService(repository: TaskRepositoryMock())
        let invalidData = CreateTaskData(title: "")

        // When / Then
        await XCTAssertThrowsErrorAsync(try await service.create(invalidData)) { error in
            XCTAssertTrue(error is ValidationError)
        }
    }
}
```

> `XCTAssertThrowsErrorAsync` のような async 用ヘルパーが必要なら、テストターゲット側に拡張を用意します。

### モックの作成

```swift
// プロトコルに対するモック
final class TaskRepositoryMock: TaskRepositoryProtocol {
    var stubFindAll: [Task] = []
    var stubFindById: Task?
    private(set) var savedTasks: [Task] = []
    private(set) var deletedIds: [UUID] = []

    func findAll() async throws -> [Task] { stubFindAll }
    func findById(_ id: UUID) async throws -> Task? { stubFindById }
    func save(_ task: Task) async throws -> Task {
        savedTasks.append(task)
        return task
    }
    func delete(id: UUID) async throws { deletedIds.append(id) }
}
```

## リファクタリング

### マジックナンバーの排除

```swift
// ✅ 良い例
private enum RetryConfig {
    static let maxAttempts = 3
    static let delay: Duration = .seconds(1)
}

for attempt in 0..<RetryConfig.maxAttempts {
    do { return try await fetchData() } catch {
        if attempt < RetryConfig.maxAttempts - 1 {
            try? await Task.sleep(for: RetryConfig.delay)
        }
    }
}
```

### 関数の抽出

```swift
// ✅ 良い例
func processOrder(_ order: Order) async throws -> Order {
    try validate(order)
    var processed = order
    processed.total = calculateTotal(items: order.items)
    processed = applyDiscount(processed)
    return try await repository.save(processed)
}

private func validate(_ order: Order) throws {
    guard !order.items.isEmpty else {
        throw ValidationError(field: "items", message: "商品が選択されていません")
    }
}

private func calculateTotal(items: [OrderItem]) -> Decimal {
    items.reduce(0) { $0 + $1.price * Decimal($1.quantity) }
}

private func applyDiscount(_ order: Order) -> Order {
    guard let coupon = order.coupon else { return order }
    var copy = order
    copy.total = order.total * (1 - coupon.discountRate)
    return copy
}
```

## チェックリスト

実装完了前に確認:

### コード品質
- [ ] 命名が Swift API Design Guidelines に沿っている
- [ ] 関数が単一の責務を持っている
- [ ] マジックナンバーがない
- [ ] 型注釈・アクセス制御が適切
- [ ] エラーハンドリングが実装されている(`throws` / `LocalizedError`)
- [ ] 強制アンラップ(`!`)を不必要に使っていない

### 並行処理
- [ ] UI 更新が `@MainActor` で行われている
- [ ] 重い処理がメインスレッドを止めていない
- [ ] `Task` の `[weak self]` キャプチャ
- [ ] 適切に `cancel()` されている

### セキュリティ
- [ ] 入力検証が実装されている
- [ ] 機密情報がハードコードされていない / Keychain に保存されている
- [ ] ATS を不必要に緩和していない

### SwiftUI
- [ ] 不必要な再描画を避ける構造になっている
- [ ] Preview が用意されている
- [ ] アクセシビリティ(VoiceOver / Dynamic Type)が考慮されている
- [ ] ダークモードに対応している

### テスト
- [ ] ロジック層のユニットテストが書かれている
- [ ] 主要なエラーパスがテストされている
- [ ] テスト名が `test_対象_条件_期待結果` 形式

### ツール
- [ ] `xcodebuild build` が通る
- [ ] `xcodebuild test` が通る
- [ ] `swiftlint` がエラーなし
- [ ] `swift-format lint` がエラーなし
