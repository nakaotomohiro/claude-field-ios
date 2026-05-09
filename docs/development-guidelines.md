# 開発ガイドライン (Development Guidelines)

> 本書は `docs/architecture.md` と `docs/repository-structure.md` で定義された技術スタック・ディレクトリ構造を前提とした、コーディング規約・開発プロセスを定める。
> 矛盾する記述があった場合は、本書 → アーキテクチャ設計 → リポジトリ構造定義の順で参照する。

---

## 1. コーディング規約

### 1.1 基本原則

- Apple 公式の **Swift API Design Guidelines** に従う（<https://www.swift.org/documentation/api-design-guidelines/>）
- 値型（`struct`）を基本とし、参照が必要なときだけ `final class` / `actor`
- 継承を意図しない `class` には必ず `final` を付ける
- 公開 API は型注釈を明示、ローカル変数は型推論を活用
- アクセス制御は最小限から始める（`private` → `fileprivate` → `internal` → `public`）

### 1.2 命名規則

#### 変数・関数

```swift
// ✅ 良い例
let weeklyTargetCount = 5
var habitsWithTodayStatus: [HabitWithTodayStatus] = []
let isPremiumActive = true
let hasShownATTPrompt = false

func toggleDone(habitId: UUID, on date: Date) async throws -> ToggleResult { ... }
func formatStreakLabel(_ count: Int) -> String { ... }

// ❌ 悪い例
let cnt = 5
var data: [Any] = []
func toggle(_ id: UUID) { ... }
```

**原則**:
- 変数: lowerCamelCase、名詞または名詞句
- 関数: lowerCamelCase、動詞で始める
- 定数: lowerCamelCase（Swift では UPPER_SNAKE_CASE は使わない）
- Boolean: `is` / `has` / `should` / `can` で始める

#### 型

```swift
struct Habit { ... }
final class TodayViewModel { ... }
enum RecordStatus { case done, skip, undone }
protocol HabitServiceProtocol { ... }      // 具象実装と区別するため Protocol 接尾辞を採用
```

> プロトコル名: 本プロジェクトでは `[Name]ServiceProtocol` / `[Name]RepositoryProtocol` のように接尾辞付き命名を採用（具象実装ファイルとの混同を避けるため）。Apple 標準の `Hashable`, `Equatable` 等とは命名思想が異なる点に注意。

#### ファイル名

| 内容 | 命名 |
|------|------|
| 型ファイル | 主要型と同名（`Habit.swift`, `TodayView.swift`） |
| プロトコルファイル | `[Name]Protocol.swift` |
| 拡張ファイル | `[Type]+[Concern].swift` |
| テストファイル | `[対象]Tests.swift` |

詳細は [`repository-structure.md`](./repository-structure.md) を参照。

### 1.3 コードフォーマット

- **インデント**: 4 スペース（Xcode デフォルト）
- **行の長さ**: 最大 120 文字
- **末尾カンマ**: 配列・辞書リテラルでは付ける（差分が見やすい）

ツール設定:
- `.swiftlint.yml`: `line_length: 120`、`type_body_length: 300`、`function_body_length: 60`
- `.swift-format`: `lineLength: 120`、`indentation: { spaces: 4 }`

### 1.4 関数設計

- **関数の長さ**: 30 行以内が目標、60 行を超えたら分割を検討
- **引数の数**: 4 個以上になったら `struct` でまとめる
- **単一責務**: 「計算」と「整形」は分ける、「保存」と「通知発火」は分ける

```swift
// ✅ 良い例: 引数を構造化
struct CreateHabitData {
    var name: String
    var genre: HabitGenre
    var estimatedMinutes: Int?
    var weeklyTargetCount: Int
}

func create(_ data: CreateHabitData) async throws -> Habit { ... }
```

### 1.5 エラーハンドリング

#### エラー型

`Core/Errors/AppError.swift` に集約された `LocalizedError` 準拠の単一型を利用する。

```swift
enum AppError: LocalizedError {
    case validation(field: String, message: String)
    case freeLimitExceeded(limit: Int)
    case storage(underlying: Error)
    case purchase(underlying: Error)
    case purchaseCancelled
    case adLoadFailed
    case unknown(Error)

    var errorDescription: String? {
        switch self {
        case .validation(_, let message): message
        case .freeLimitExceeded(let limit): "無料版では \(limit) 個までしか登録できません"
        case .storage: "データの保存に失敗しました"
        case .purchase: "購入処理に失敗しました"
        case .purchaseCancelled: "購入がキャンセルされました"
        case .adLoadFailed: "広告の読み込みに失敗しました"
        case .unknown: "予期しないエラーが発生しました"
        }
    }
}
```

#### 原則

- 失敗が起こりうる処理は `throws` を付ける
- `try?` で握り潰さない（テスト容易性が下がる）
- 強制アンラップ `!` / `try!` は使わない（`#Preview` 内のスタブ等の例外を除く）
- ViewModel でドメイン例外を `AppError` に正規化してから `errorMessage` に反映

```swift
// ✅ 良い例
func toggleDone(habitId: UUID) async {
    do {
        let result = try await recordService.toggleDone(habitId: habitId, date: .today)
        await feedbackService.play(level: result.feedbackLevel)
    } catch let error as AppError {
        errorMessage = error.errorDescription
    } catch {
        errorMessage = AppError.unknown(error).errorDescription
    }
}
```

### 1.6 並行処理

- ViewModel は `@MainActor` を明示
- ドメインロジック (`Core/Domain/`) は `struct` の純粋関数として実装し、Actor 隔離不要
- 連続発火する処理（検索・トグル）は `Task` ハンドルを保持して直前操作をキャンセル
- `Task` 内で `self` を参照する場合は `[weak self]` で循環参照を回避

```swift
@MainActor
@Observable
final class TodayViewModel {
    private(set) var habitsWithStatus: [HabitWithTodayStatus] = []
    private(set) var errorMessage: String?
    private var loadTask: Task<Void, Never>?

    func load() {
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let items = try await habitService.fetchTodayList()
                if !Task.isCancelled {
                    self.habitsWithStatus = items
                }
            } catch {
                self.errorMessage = (error as? LocalizedError)?.errorDescription ?? "エラーが発生しました"
            }
        }
    }

    deinit { loadTask?.cancel() }
}
```

### 1.7 SwiftUI の書き方

#### View は表示に専念

```swift
// ✅ 良い例
struct HabitRow: View {
    let item: HabitWithTodayStatus
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: item.habit.genre.iconSystemName)
                .foregroundStyle(item.habit.genre.color)
            Text(item.habit.name)
                .font(.body)
            Spacer()
            StatusToggleButton(status: item.todayStatus, onTap: onToggle)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(item.accessibilityLabel)
    }
}
```

#### 状態管理の使い分け

| 状態のスコープ | 採用 | 例 |
|--------------|------|-----|
| View 内のローカル状態 | `@State` | フォーム入力中の文字、シートの開閉 |
| 親 → 子 | `@Binding` | サブビューへのトグル状態 |
| 画面の ViewModel | `@Bindable` + `@Observable` | `TodayViewModel` |
| アプリ全体の共有 | `@Environment(\.container)` | `AppContainer` |

> `ObservableObject` / `@Published` は使用しない（`@Observable` に統一）。

#### Preview を必ず用意

```swift
#Preview("通常") {
    HabitRow(item: .stub, onToggle: {})
}

#Preview("ダーク") {
    HabitRow(item: .stub, onToggle: {}).preferredColorScheme(.dark)
}

#Preview("Dynamic Type 最大") {
    HabitRow(item: .stub, onToggle: {})
        .environment(\.sizeCategory, .accessibilityExtraExtraExtraLarge)
}
```

### 1.8 コメント規約

#### 何を書く

- 「**なぜ**そう書いたか」（非自明な理由・制約・ワークアラウンド）
- 公開 API のドキュメンテーションコメント `///`

#### 何を書かない

- コードを見れば分かること
- 過去の経緯（PR 説明・コミットメッセージで残す）

```swift
// ✅ 良い例: なぜを説明
/// SwiftUI の transaction を抑制して、アニメーションせずに状態を確定させる。
/// （Done → Undone のロールバック時にちらつきを防ぐため）
withTransaction(.init(animation: nil)) {
    self.flag = true
}

// ❌ 悪い例: 何を書いてあるかを書く
// インデックスをインクリメント
i += 1
```

#### TODO / FIXME

```swift
// TODO: ウィジェット導入時に App Group 共有ストアに切替（Issue #42）
// FIXME: 大量レコード（5000件超）でレポート計算が遅い（Issue #67）
```

### 1.9 セキュリティ

- StoreKit 2 のレシート / 課金状態は **Keychain** に保存（`UserDefaults` は使わない）
- `Info.plist` に `NSAllowsArbitraryLoads` を追加しない
- ログ出力に個人情報・レシートを含めない（`os.Logger` の `.private` 修飾子を活用）
- API キー等のハードコード禁止（AdMob ID は `Info.plist`、本番／開発で `xcconfig` で切替）

### 1.10 パフォーマンス

- ID ルックアップは `Dictionary` を使う（`first(where:)` を避ける）
- リストは `LazyVStack` / `List` で遅延描画
- 重い処理は `Task.detached(priority: .userInitiated)` でバックグラウンド実行
- SwiftUI の不要再描画を避けるため、子 View には必要な値のみ渡す

---

## 2. Git 運用ルール

### 2.1 ブランチ戦略

MVP 段階は単独開発を想定し、**シンプルな Trunk-based 寄り** の運用とする:

| ブランチ | 役割 |
|---------|------|
| `main` | 常に TestFlight に出せる安定版。直接 push 禁止 |
| `feature/[機能名]` | 新機能開発（例: `feature/widget`） |
| `fix/[修正内容]` | バグ修正（例: `fix/streak-skip-bug`） |
| `refactor/[対象]` | リファクタリング（例: `refactor/extract-feedback-service`） |
| `chore/[内容]` | 設定・依存関係更新等 |

ブランチ運用:
- `main` から作業ブランチを切る
- 作業完了 → PR 作成 → セルフレビュー → マージ
- マージは **Squash and merge** を基本（`main` の履歴を線形に保つ）

> チーム化するタイミングで `develop` ブランチ + Git Flow への移行を検討。

### 2.2 コミットメッセージ規約 (Conventional Commits)

```
<type>(<scope>): <subject>

<body>

<footer>
```

#### Type

| Type | 用途 |
|------|------|
| `feat` | 新機能 |
| `fix` | バグ修正 |
| `docs` | ドキュメント |
| `style` | フォーマット |
| `refactor` | リファクタリング |
| `perf` | パフォーマンス改善 |
| `test` | テスト追加・修正 |
| `chore` | ビルド・依存関係更新 |

#### Scope（任意）

機能エリア / レイヤー名を入れる:
- `today`, `report`, `paywall`, `widget`, `entitlement`, `feedback`, `domain`, `ci`

#### 例

```
feat(today): 連続達成時の効果音を実装

- FeedbackService に4種類の演出パターンを追加
- streak 判定を FeedbackLevelDeterminer に集約
- マナーモード時のサウンド抑止を追加

Closes #15
```

```
fix(record): Skip が連続を中断しないよう修正

仕様では Skip は連続を維持するべきところ、Skip 日があると streak が
0 にリセットされていた。StreakCalculator のループ条件を修正。
```

### 2.3 プルリクエストプロセス

#### PR 作成前のセルフチェック

- [ ] `xcodebuild build` が通る
- [ ] `xcodebuild test` が通る
- [ ] `swiftlint lint --strict` が通る
- [ ] `swift-format lint -r "src/Daily Actions/"` が通る
- [ ] 既存テストが壊れていない
- [ ] 新規ロジックに対するテストを追加した

#### PR テンプレート

```markdown
## 概要
[変更内容の1-2文サマリ]

## 背景・理由
[なぜこの変更が必要か。関連 Issue / 仕様書セクションへのリンク]

## 変更内容
- [変更点1]
- [変更点2]

## 動作確認
- [ ] iPhone 15 シミュレータ / iOS 17 で確認
- [ ] iPad（任意の機種）/ iOS 17 で確認
- [ ] ダークモードで確認
- [ ] VoiceOver 有効状態で確認（UI 変更がある場合）
- [ ] StoreKit Configuration File でサンドボックス購入を確認（課金関連の変更がある場合）

## スクリーンショット / 動画
[UI 変更がある場合に添付]

## 関連
Closes #[Issue 番号]
関連: [仕様書セクション]
```

#### マージの条件

- 全てのチェック項目にチェックが入っている
- セルフレビュー（Files changed タブで自分で読み返す）完了
- レビュアー1名以上の承認（チーム化後）

---

## 3. テスト戦略

### 3.1 テストピラミッド

```
        /\
       /UI\           少数（ハッピーパス + 課金導線）
      /----\
     / 統合 \         中程度（Repository + 実 SwiftData）
    /--------\
   / ユニット  \      多数（Domain / Service / ViewModel）
  /------------\
```

詳細な配置は [`repository-structure.md`](./repository-structure.md) のテスト構造セクション参照。

### 3.2 カバレッジ目標

| レイヤー | カバレッジ目標 |
|---------|--------------|
| `Core/Domain/`（純粋ロジック） | **90% 以上** |
| `Core/Services/` | **80% 以上** |
| `Core/Repositories/` | **70% 以上** |
| `ViewModels` | **60% 以上** |
| `Features/` の View | スナップショットで補完（必須としない） |

### 3.3 テスト命名規則

**パターン**: `test_対象_条件_期待結果`

```swift
// ✅ 良い例
func test_currentStreak_consecutiveDones_returnsCorrectCount()
func test_currentStreak_skipDoesNotResetStreak_returnsCorrectCount()
func test_toggleDone_secondConsecutiveDay_returnsStreak2Level()
func test_create_freeUserWithFiveHabits_throwsFreeLimitExceeded()

// ❌ 悪い例
func test1()
func testItWorks()
func testStreak()
```

### 3.4 Given-When-Then パターン

```swift
final class StreakCalculatorTests: XCTestCase {
    func test_currentStreak_skipDoesNotResetStreak_returnsCorrectCount() {
        // Given
        let calculator = StreakCalculator()
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_700_000_000))
        let records: [DailyRecord] = [
            .stub(date: today, status: .done),
            .stub(date: today.advanced(byDays: -1, calendar: calendar), status: .skip),
            .stub(date: today.advanced(byDays: -2, calendar: calendar), status: .done),
        ]

        // When
        let streak = calculator.currentStreak(records: records, today: today, calendar: calendar)

        // Then
        XCTAssertEqual(streak, 2, "Skip 日は連続を中断しないが、加算もしない")
    }
}
```

### 3.5 モックの作成

`Daily ActionsTests/Helpers/Mock*.swift` に集約。プロトコルに対する単純なモックを用意し、テスト側で `stubbed*` を差し込むパターンを統一。

```swift
final class MockHabitRepository: HabitRepositoryProtocol {
    var stubbedHabits: [Habit] = []
    private(set) var saved: [Habit] = []
    private(set) var deletedIds: [UUID] = []

    func findAll(includeArchived: Bool) async throws -> [Habit] { stubbedHabits }
    func findById(_ id: UUID) async throws -> Habit? { stubbedHabits.first { $0.id == id } }
    func save(_ habit: Habit) async throws { saved.append(habit) }
    func delete(id: UUID) async throws { deletedIds.append(id) }
    func updateSortOrders(_ orderedIds: [UUID]) async throws { }
}
```

### 3.6 SwiftData のテスト

Repository テストでは in-memory `ModelContainer` を使う:

```swift
extension ModelContainerFactory {
    static func makeInMemory() throws -> ModelContainer {
        let schema = Schema([Habit.self, DailyRecord.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }
}
```

### 3.7 StoreKit 2 のテスト

- Xcode の **StoreKit Configuration File** を作成し、月額・年額プランを定義
- UI テスト時はその構成ファイルを Scheme で指定して購入フローを実行

---

## 4. コードレビュー基準

### 4.1 レビューポイント

#### 機能性
- [ ] 受け入れ条件（PRD・機能設計書）を満たしているか
- [ ] エッジケース（空データ・タイムゾーン跨ぎ・週境界・無料制限到達）が考慮されているか
- [ ] エラーパスが UI に反映されているか

#### 可読性
- [ ] 命名が `Swift API Design Guidelines` に沿っているか
- [ ] 強制アンラップ（`!` / `try!`）を不必要に使っていないか
- [ ] 複雑なロジックに「なぜ」を説明する `///` または `//` コメントがあるか

#### 保守性
- [ ] 重複コードがないか
- [ ] レイヤー責務が分離されているか（特に View でビジネスロジック・Repository 直叩きをしていないか）
- [ ] アクセス制御が最小限か（`private` の活用）

#### パフォーマンス
- [ ] メインスレッドで重い処理を行っていないか
- [ ] `Task` の `[weak self]` キャプチャ
- [ ] 不必要な SwiftUI の再描画を起こす書き方をしていないか

#### セキュリティ
- [ ] 機密情報を `UserDefaults` ではなく `Keychain` に保存しているか
- [ ] ATS を不必要に緩和していないか
- [ ] 入力検証が Service レイヤーに実装されているか
- [ ] エラーメッセージに機密情報が含まれていないか

#### iOS 固有
- [ ] 必要な権限要求（Privacy 文言）が `Info.plist` に記載されているか
- [ ] アクセシビリティ（VoiceOver / Dynamic Type）が考慮されているか
- [ ] ダークモードに対応しているか
- [ ] iPad で破綻しないか（Universal アプリのため）

### 4.2 レビューコメントの書き方

**建設的なフィードバック**:

```markdown
## ✅ 良い例
このループは O(n²) になっています。ID で索引化して O(n) にできます:

```swift
let recordsByDate = Dictionary(uniqueKeysWithValues:
    records.map { (calendar.startOfDay(for: $0.date), $0) })
```

## ❌ 悪い例
この書き方は良くないです。
```

**優先度の明示**:
- `[必須]`: 修正必須
- `[推奨]`: 修正推奨
- `[提案]`: 検討してほしい
- `[質問]`: 理解のための質問

---

## 5. 開発環境セットアップ

### 5.1 必要なツール

| ツール | バージョン | インストール方法 |
|--------|-----------|-----------------|
| macOS | Sonoma (14) 以降 | — |
| Xcode | 15.4 以降 | App Store |
| SwiftLint | 0.55 以降 | `brew install swiftlint` |
| swift-format | 510.1 以降 | `brew install swift-format` |
| Git | latest | `brew install git`（macOS 標準でも可） |

### 5.2 セットアップ手順

```bash
# 1. リポジトリクローン
git clone [URL]
cd claude-field-ios

# 2. ツールのインストール
brew install swiftlint swift-format

# 3. Xcode プロジェクトを開く
open "src/Daily Actions/Daily Actions.xcodeproj"

# 4. 動作確認（CLI）
SCHEME="Daily Actions"
DESTINATION="platform=iOS Simulator,name=iPhone 15"
PROJECT="src/Daily Actions/Daily Actions.xcodeproj"

xcodebuild -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" build
xcodebuild test -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION"

# 5. Lint / Format チェック
swiftlint lint "src/Daily Actions/"
swift-format lint -r "src/Daily Actions/"

# 6. Format 自動適用（必要な場合）
swift-format format -i -r "src/Daily Actions/"
```

### 5.3 推奨開発ツール

| ツール | 用途 |
|--------|------|
| SF Symbols | アイコン選定 |
| Accessibility Inspector | アクセシビリティ確認 |
| Instruments（Time Profiler / Animation Hitches / Allocations） | パフォーマンス計測 |
| StoreKit Configuration File | サンドボックス購入テスト |

### 5.4 推奨 Xcode 設定

- **Editor → Default Text Encoding**: UTF-8
- **Editor → Indentation**: Spaces / Tab Width: 4 / Indent Width: 4
- **Source Control → Author**: 個人 / 組織アカウント
- **Behaviors → Build Succeeds**: テスト失敗時に Issue Navigator を開く

---

## 6. 品質自動化

### 6.1 MVP 段階

CI は導入せず、ローカル品質チェックを Git フックで自動化:

`.git/hooks/pre-commit`（または [pre-commit](https://pre-commit.com/) を導入）:

```bash
#!/bin/bash
set -e

# フォーマットチェック
swift-format lint -r "src/Daily Actions/" || {
    echo "❌ swift-format lint で違反があります。'swift-format format -i -r src/' で修正してください"
    exit 1
}

# Lint
swiftlint lint --strict --quiet "src/Daily Actions/" || {
    echo "❌ SwiftLint で違反があります"
    exit 1
}
```

`.git/hooks/pre-push`:

```bash
#!/bin/bash
set -e

SCHEME="Daily Actions"
PROJECT="src/Daily Actions/Daily Actions.xcodeproj"
DESTINATION="platform=iOS Simulator,name=iPhone 15"

xcodebuild test -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" -quiet
```

### 6.2 Post-MVP（CI 導入時）

**Xcode Cloud** または **GitHub Actions（macOS runner）** を採用候補とする。

ジョブ:
- `swiftlint lint --strict`
- `swift-format lint -r src/`
- `xcodebuild build`（Debug / Release）
- `xcodebuild test`（ユニット + UI）
- TestFlight への自動配信（main ブランチへのマージ時）

---

## 7. 実装完了前のチェックリスト

実装が完了したら、以下を確認してから PR を出す:

### コード品質
- [ ] 命名が Swift API Design Guidelines に沿っている
- [ ] 関数が単一の責務を持っている（30 行以内が目安）
- [ ] マジックナンバーがない（`enum AppConstants` などに集約）
- [ ] 強制アンラップ（`!` / `try!`）を不必要に使っていない
- [ ] 型注釈・アクセス制御が適切（最小限）

### レイヤー
- [ ] View でビジネスロジック・Repository 直叩きをしていない
- [ ] ViewModel が `import SwiftUI` していない
- [ ] `Core/Domain/` / `Core/Models/` で `import SwiftUI` していない
- [ ] Feature 同士の直接参照がない

### 並行処理
- [ ] UI 更新が `@MainActor` で行われている
- [ ] 重い処理がメインスレッドを止めていない
- [ ] `Task` の `[weak self]` キャプチャ
- [ ] 連続発火する処理は前 Task をキャンセル

### セキュリティ
- [ ] 機密情報が `Keychain` に保存されている
- [ ] ATS を不必要に緩和していない
- [ ] 入力検証が Service 層にある

### SwiftUI
- [ ] 不必要な再描画を避ける構造（必要な値のみ子に渡す）
- [ ] `#Preview` が用意されている（通常 / ダーク / Dynamic Type 最大）
- [ ] アクセシビリティ（accessibilityLabel）が設定されている
- [ ] ダークモードで確認済み

### テスト
- [ ] ロジック層のユニットテストが書かれている
- [ ] 主要なエラーパスがテストされている
- [ ] テスト名が `test_対象_条件_期待結果` 形式

### ツール
- [ ] `xcodebuild build` が通る
- [ ] `xcodebuild test` が通る
- [ ] `swiftlint lint --strict` がエラーなし
- [ ] `swift-format lint` がエラーなし
