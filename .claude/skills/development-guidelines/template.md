# 開発ガイドライン (Development Guidelines / iOS / Swift)

## コーディング規約

### 命名規則

#### 変数・関数

**Swift**:
```swift
// ✅ 良い例
let userProfileData = fetchUserProfile()
func calculateTotalPrice(items: [CartItem]) -> Decimal { ... }

// ❌ 悪い例
let data = fetch()
func calc(_ arr: [Any]) -> Decimal { ... }
```

**原則**:
- 変数: lowerCamelCase、名詞または名詞句
- 関数: lowerCamelCase、動詞で始める
- 定数: lowerCamelCase(Swift では UPPER_SNAKE_CASE は使わない)
- Boolean: `is`, `has`, `should`, `can` で始める

#### 型(struct / class / enum / protocol)

```swift
// 型は UpperCamelCase
struct Task { ... }
final class TaskListViewModel { ... }
enum TaskStatus { case todo, inProgress, completed }
protocol TaskRepository { ... }   // Apple 流: 接尾辞や I 接頭辞はつけない
```

> Apple 公式の「Swift API Design Guidelines」に従うのが基本(<https://www.swift.org/documentation/api-design-guidelines/>)。

### コードフォーマット

**インデント**: 4 スペース(Xcode デフォルト)
**行の長さ**: 最大 120 文字(swift-format 設定で `lineLength: 120`)

ツール:
- **SwiftLint**: コーディング規約違反を検出
- **swift-format**: 自動整形

**例**:
```swift
struct TaskListView: View {
    @StateObject private var viewModel: TaskListViewModel

    var body: some View {
        List(viewModel.tasks) { task in
            TaskRow(task: task)
        }
    }
}
```

### コメント規約

**型・関数のドキュメンテーションコメント (`///`)**:
```swift
/// 指定された条件でタスクの合計数を計算する
///
/// - Parameters:
///   - tasks: 計算対象のタスク配列
///   - filter: フィルター条件(任意)
/// - Returns: タスクの合計数
/// - Throws: `ValidationError` データが不正な場合
func countTasks(_ tasks: [Task], filter: TaskFilter? = nil) throws -> Int {
    ...
}
```

**インラインコメント**:
```swift
// ✅ 良い例: なぜそうするかを説明
// バックグラウンドキューで重い計算を行い、結果のみメインスレッドへ反映
let result = await Task.detached(priority: .userInitiated) {
    expensiveCompute()
}.value

// ❌ 悪い例: コードを見れば分かることを書く
// インデックスをインクリメント
i += 1
```

### エラーハンドリング

**原則**:
- 失敗が起こりうる処理は `throws`
- ドメインに即した `enum: Error` を定義(`LocalizedError` を準拠して UI 向け文言を提供)
- `try?` で握り潰さない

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

func create(_ data: CreateTaskData) async throws -> Task {
    guard !data.title.isEmpty else {
        throw TaskError.validation(field: "title", message: "タイトルは必須です")
    }
    do {
        return try await repository.save(.init(data: data))
    } catch {
        throw TaskError.storage(underlying: error)
    }
}
```

## Git 運用ルール

### ブランチ戦略

**ブランチ種別**:
- `main`: 本番 / TestFlight に出せる安定版
- `develop`: 開発の最新状態(規模に応じて利用)
- `feature/[機能名]`: 新機能開発
- `fix/[修正内容]`: バグ修正
- `refactor/[対象]`: リファクタリング

```
main
  └─ develop
      ├─ feature/task-list
      ├─ feature/auth
      └─ fix/login-crash
```

### コミットメッセージ規約 (Conventional Commits)

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Type**:
- `feat`: 新機能
- `fix`: バグ修正
- `docs`: ドキュメント
- `style`: フォーマット
- `refactor`: リファクタリング
- `perf`: パフォーマンス改善
- `test`: テスト
- `chore`: ビルド・補助ツール

**例**:
```
feat(task): タスクの優先度設定機能を追加

ユーザーがタスクに優先度(高/中/低)を設定できるようにしました。
- Task に priority プロパティを追加
- TaskRow に優先度バッジを表示
- 優先度フィルタを実装

Closes #123
```

### プルリクエストプロセス

**作成前のチェック**:
- [ ] ビルドが通る (`xcodebuild build`)
- [ ] テストがパス (`xcodebuild test`)
- [ ] SwiftLint が通る (`swiftlint`)
- [ ] swift-format が通る (`swift-format lint -r src/`)
- [ ] 競合が解決されている

**PR テンプレート**:
```markdown
## 概要
[変更内容の簡潔な説明]

## 変更理由
[なぜこの変更が必要か]

## 変更内容
- [変更点1]
- [変更点2]

## 動作確認
- [ ] iPhone 15 シミュレータ / iOS 17 で確認
- [ ] iPhone SE (第3世代) / iOS 16 で確認
- [ ] ダークモードで確認
- [ ] VoiceOver で確認(該当する場合)

## スクリーンショット / 画面録画
[該当する場合]

## 関連Issue
Closes #[Issue番号]
```

**レビュープロセス**:
1. セルフレビュー(Files changed タブで自分のコードを読み返す)
2. CI による自動チェック(Lint / Build / Test)
3. レビュアーアサイン
4. レビューフィードバック対応
5. 承認後マージ

## テスト戦略

### テストの種類

#### ユニットテスト (XCTest)

**対象**: ViewModel、Service、Repository、ドメインロジック

**カバレッジ目標**: ロジック層 80% 以上

**例**:
```swift
final class TaskServiceTests: XCTestCase {
    func test_create_validData_returnsTask() async throws {
        // Given
        let repository = TaskRepositoryMock()
        let service = TaskService(repository: repository)
        let data = CreateTaskData(title: "テストタスク")

        // When
        let task = try await service.create(data)

        // Then
        XCTAssertEqual(task.title, "テストタスク")
        XCTAssertEqual(repository.savedTasks.count, 1)
    }

    func test_create_emptyTitle_throwsValidation() async {
        let service = TaskService(repository: TaskRepositoryMock())
        let data = CreateTaskData(title: "")

        do {
            _ = try await service.create(data)
            XCTFail("ValidationError が投げられるはず")
        } catch let error as TaskError {
            guard case .validation = error else {
                XCTFail("validation エラーであるべき: \(error)")
                return
            }
        } catch {
            XCTFail("unexpected error: \(error)")
        }
    }
}
```

#### スナップショットテスト(任意)

**対象**: 主要 SwiftUI 画面・コンポーネント

**ライブラリ**: 例) [pointfreeco/swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing)

#### UI テスト (XCTest UI Testing)

**対象**: ユーザーシナリオの E2E

**例**:
```swift
final class TaskFlowUITests: XCTestCase {
    func test_addTaskAndComplete() {
        let app = XCUIApplication()
        app.launch()

        app.buttons["タスクを追加"].tap()
        app.textFields["title"].tap()
        app.textFields["title"].typeText("買い物に行く")
        app.buttons["保存"].tap()

        XCTAssertTrue(app.staticTexts["買い物に行く"].exists)

        app.staticTexts["買い物に行く"].swipeLeft()
        app.buttons["完了"].tap()
        XCTAssertTrue(app.images["completed.icon"].exists)
    }
}
```

### テスト命名規則

**パターン**: `test_対象_条件_期待結果`

```swift
// ✅ 良い例
func test_create_emptyTitle_throwsValidationError() async { }
func test_findById_existingId_returnsTask() async throws { }
func test_delete_nonExistentId_throwsNotFoundError() async { }

// ❌ 悪い例
func test1() { }
func testItWorks() { }
```

### モック・スタブの使用

**原則**:
- 外部依存(API、DB、Keychain、ファイル)はプロトコルを介して注入し、テストではモック実装に差し替える
- ドメインロジックは実装をそのまま使う

```swift
final class TaskRepositoryMock: TaskRepositoryProtocol {
    var stubbedTasks: [Task] = []
    private(set) var savedTasks: [Task] = []

    func findAll() async throws -> [Task] { stubbedTasks }
    func save(_ task: Task) async throws -> Task {
        savedTasks.append(task)
        return task
    }
    // ...
}
```

## コードレビュー基準

### レビューポイント

**機能性**:
- [ ] 要件を満たしているか
- [ ] エッジケース・エラーパスが考慮されているか
- [ ] エラーハンドリングが適切か(LocalizedError、UI への反映)

**可読性**:
- [ ] 命名が Apple のガイドラインに沿っているか
- [ ] 不要な強制アンラップ(`!`)がないか
- [ ] 複雑なロジックに `///` コメントがあるか

**保守性**:
- [ ] 重複がないか
- [ ] 責務が明確に分離されているか(View / ViewModel / Service / Repository)
- [ ] アクセス制御が最小限か(`private` / `fileprivate` の活用)

**パフォーマンス**:
- [ ] メインスレッドで重い処理を行っていないか
- [ ] 強参照循環(`self` キャプチャ)がないか
- [ ] 不必要な SwiftUI の再描画を起こす書き方をしていないか

**セキュリティ**:
- [ ] 機密情報を `UserDefaults` ではなく `Keychain` に保存しているか
- [ ] ATS を不必要に緩和していないか
- [ ] 入力検証が実装されているか
- [ ] エラーメッセージに機密情報が含まれていないか

**iOS 固有**:
- [ ] 必要な権限要求(Privacy 文言)が `Info.plist` に記載されているか
- [ ] アクセシビリティ(VoiceOver / Dynamic Type)が考慮されているか
- [ ] ダークモードに対応しているか
- [ ] iPad 対応が必要な場合に確認しているか

### レビューコメントの書き方

**建設的なフィードバック**:
```markdown
## ✅ 良い例
このループは O(n²) になっています。`Set` を使うと O(n) に改善できます:

```swift
let existingIds = Set(currentTasks.map { $0.id })
let newOnly = incoming.filter { !existingIds.contains($0.id) }
```

## ❌ 悪い例
この書き方は良くないです。
```

**優先度の明示**:
- `[必須]`: 修正必須
- `[推奨]`: 修正推奨
- `[提案]`: 検討してほしい
- `[質問]`: 理解のための質問

## 開発環境セットアップ

### 必要なツール

| ツール | バージョン | インストール方法 |
|--------|-----------|-----------------|
| macOS | [Sonoma 以降など] | — |
| Xcode | [version] | App Store |
| SwiftLint | latest | `brew install swiftlint` |
| swift-format | Xcode に同梱 / 個別 | `brew install swift-format` |
| Git | latest | `brew install git` |

### セットアップ手順

```bash
# 1. リポジトリのクローン
git clone [URL]
cd [project-name]

# 2. Xcode で src/ 配下のプロジェクトを開く
open src/MyApp.xcodeproj

# 3. SwiftLint / swift-format のインストール
brew install swiftlint swift-format

# 4. 動作確認
xcodebuild -project src/MyApp.xcodeproj -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 15' build

xcodebuild test -project src/MyApp.xcodeproj -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 15'

swiftlint lint src/
swift-format lint -r src/
```

### 推奨開発ツール

- **SF Symbols**: アイコン選定用 Apple 公式アプリ
- **Reveal / Xcode View Hierarchy Debugger**: View 階層のデバッグ
- **Instruments**: パフォーマンス計測 (Time Profiler / Animation Hitches / Allocations / Leaks)
- **Accessibility Inspector**: アクセシビリティ確認
