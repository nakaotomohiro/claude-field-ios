# 機能設計書 (Functional Design Document)

> 本書は `docs/product-requirements.md` のMVP要件（P0）を技術的に実現するための設計を定義する。
> Post-MVP（F-10〜F-16）の詳細設計は本書のスコープ外とし、データモデル設計でのみ拡張余地を残す。

## システム構成図

MVVM + Repository を基本とし、Service レイヤーをドメインロジックの集約点として置く。広告・課金・サウンド等の外部依存は Service の下位プロトコル経由で抽象化する。

```mermaid
graph TB
    User[ユーザー]
    Widget[WidgetKit<br/>Post-MVP]

    subgraph App[Daily Actions App]
        View[View レイヤー<br/>SwiftUI]
        ViewModel[ViewModel レイヤー<br/>@Observable]
        Service[Service / UseCase レイヤー]
        Repository[Repository レイヤー]
    end

    subgraph Infra[Infrastructure]
        SwiftData[(SwiftData<br/>習慣・記録)]
        UserDefaults[(UserDefaults<br/>設定)]
        Keychain[(Keychain<br/>課金状態)]
        AppGroup[(App Group<br/>共有ストレージ)]
    end

    subgraph External[外部SDK]
        StoreKit[StoreKit 2]
        AdMob[Google Mobile Ads SDK]
        AVFoundation[AVFoundation<br/>サウンド]
        UNUserNotification[UserNotifications]
    end

    User --> View
    Widget -.MVP対象外.-> AppGroup
    View --> ViewModel
    ViewModel --> Service
    Service --> Repository
    Service --> StoreKit
    Service --> AdMob
    Service --> AVFoundation
    Service --> UNUserNotification
    Repository --> SwiftData
    Repository --> UserDefaults
    Repository --> Keychain
    SwiftData -.Post-MVP.-> AppGroup
```

---

## 技術スタック

| 分類 | 技術 | 選定理由 |
|------|------|----------|
| 言語 | Swift 5.10+ | iOS 17 対応・最新言語機能（Macro / Observation）を利用するため |
| UIフレームワーク | SwiftUI | 宣言的UIで習慣リストの状態反映が容易、Preview による高速開発 |
| 並行処理 | async/await + `@MainActor` | UI と非同期処理の責務分離、SwiftData との親和性 |
| 状態管理 | `@Observable`（Observation） | iOS 17+ 標準。`ObservableObject` より軽量で双方向バインドしやすい |
| 永続化（メイン） | SwiftData | SwiftUI / `@Model` との統合性が高い。CloudKit 連携も Post-MVP で容易 |
| 永続化（設定） | UserDefaults | 軽量な設定値（週起点・効果音設定等）に最適 |
| 永続化（機密） | Keychain | StoreKit 2 のレシート・課金状態の永続保管に必須 |
| ネットワーク | URLSession + async/await | MVP ではバックエンド API なし、将来用途で標準採用 |
| 課金 | StoreKit 2 | iOS 15+ の宣言的 API、トランザクション検証が標準で堅牢 |
| 広告 | Google Mobile Ads SDK (AdMob) | 国内市場でのフィルレート・収益面の実績 |
| 効果音 | AVFoundation (`AVAudioPlayer`) | 短い効果音を低レイテンシで再生でき、ハプティックとの同期が容易 |
| ハプティック | Core Haptics | 細かいフィードバック制御が可能 |
| グラフ | Swift Charts | iOS 16+ 標準、宣言的に描画可能 |
| 通知 | UserNotifications | デイリーリマインダー（ローカル通知）に必須 |
| 依存管理 | Swift Package Manager (SPM) | Xcode 標準、CocoaPods 不採用で軽量に保つ |

---

## データモデル定義

### エンティティ一覧

| エンティティ | 役割 | 永続化先 |
|-------------|------|---------|
| `Habit` | 登録された習慣（名前・ジャンル・週目標等） | SwiftData |
| `DailyRecord` | 1日 × 1習慣 の記録（Done / Skip / Undone） | SwiftData |
| `UserSettings` | 設定値（週起点、効果音、通知時刻 等） | UserDefaults |
| `EntitlementStatus` | 課金状態（Free / Premium、有効期限） | Keychain + UserDefaults キャッシュ |

> Undone の状態は実体としてレコードを持たない（DailyRecord が存在しない = Undone）方針とし、書き込みコストを最小化する。

### `Habit`（SwiftData モデル）

```swift
import Foundation
import SwiftData

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String                  // 1-30 文字
    var genre: HabitGenre             // enum（rawValue 永続化）
    var estimatedMinutes: Int?        // 任意。1-480 分
    var weeklyTargetCount: Int        // 1-7
    var sortOrder: Int                // 並び替え用
    var isArchived: Bool              // アーカイブ状態
    var createdAt: Date
    var updatedAt: Date

    // リレーション（Habit 削除時に DailyRecord を連動削除）
    @Relationship(deleteRule: .cascade, inverse: \DailyRecord.habit)
    var records: [DailyRecord] = []

    init(
        id: UUID = UUID(),
        name: String,
        genre: HabitGenre,
        estimatedMinutes: Int? = nil,
        weeklyTargetCount: Int,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.genre = genre
        self.estimatedMinutes = estimatedMinutes
        self.weeklyTargetCount = weeklyTargetCount
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
```

**制約**:
- `name`: 1〜30 文字（前後空白除去後）
- `weeklyTargetCount`: 1〜7 の整数
- `estimatedMinutes`: 1〜480（任意）
- 同一ユーザーで `id` ユニーク

### `DailyRecord`（SwiftData モデル）

```swift
@Model
final class DailyRecord {
    @Attribute(.unique) var id: UUID

    /// 記録対象日（その日の 00:00 をユーザーローカルタイムで正規化したDate）
    var date: Date

    /// ステータス（Skip もしくは Done のみを保持。Undone はレコード未作成で表現）
    var status: RecordStatus

    /// 記録時刻（演出のため、当日内の最終操作タイムスタンプを保持）
    var recordedAt: Date

    var habit: Habit?

    init(id: UUID = UUID(), date: Date, status: RecordStatus, recordedAt: Date = .now, habit: Habit) {
        self.id = id
        self.date = date
        self.status = status
        self.recordedAt = recordedAt
        self.habit = habit
    }
}
```

**制約**:
- `(habit.id, date)` は実質ユニーク（アプリ層で保証）
- `date` は必ず「当日 00:00（ユーザーローカル）」に丸め込む
- `status` は `.done` または `.skip` のみ。`.undone` 相当はレコードを削除して表現

### 列挙型・状態定義

```swift
/// ジャンル：プリセット固定（カスタムは Post-MVP）
enum HabitGenre: String, Codable, CaseIterable, Identifiable {
    case health     // 健康
    case study      // 学習
    case work       // 仕事
    case hobby      // 趣味
    case lifestyle  // 生活
    case other      // その他

    var id: String { rawValue }
}

extension HabitGenre {
    /// SF Symbols 名
    var iconSystemName: String {
        switch self {
        case .health:    "heart.fill"
        case .study:     "book.fill"
        case .work:      "briefcase.fill"
        case .hobby:     "guitars.fill"
        case .lifestyle: "house.fill"
        case .other:     "circle.fill"
        }
    }

    /// Asset Catalog のカラー名
    var colorAssetName: String {
        switch self {
        case .health:    "GenreHealth"
        case .study:     "GenreStudy"
        case .work:      "GenreWork"
        case .hobby:     "GenreHobby"
        case .lifestyle: "GenreLifestyle"
        case .other:     "GenreOther"
        }
    }
}

/// 記録ステータス
enum RecordStatus: String, Codable, CaseIterable {
    case done
    case skip
    /// 永続化されない論理状態
    case undone
}

/// 週の起点
enum WeekStartDay: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1
    case monday = 2
    var id: Int { rawValue }
}
```

### `UserSettings`（UserDefaults 経由）

```swift
struct UserSettings: Codable, Equatable {
    var weekStartDay: WeekStartDay = .sunday   // デフォルト：日曜
    var isSoundEnabled: Bool = true
    var isHapticEnabled: Bool = true
    var isDailyReminderEnabled: Bool = false
    var dailyReminderTime: DateComponents = .init(hour: 21, minute: 0)
    var hasCompletedOnboarding: Bool = false
    var hasShownATTPrompt: Bool = false
}
```

### `EntitlementStatus`

```swift
struct EntitlementStatus: Codable, Equatable {
    enum Plan: String, Codable {
        case free
        case premiumMonthly
        case premiumYearly
    }
    var plan: Plan
    var isActive: Bool
    var expirationDate: Date?    // 自動更新型サブスクの期限
    var lastVerifiedAt: Date

    var isPremium: Bool { isActive && plan != .free }
}
```

### ER 図

```mermaid
erDiagram
    HABIT ||--o{ DAILY_RECORD : has
    HABIT {
        UUID id PK
        string name
        string genre
        int estimatedMinutes
        int weeklyTargetCount
        int sortOrder
        bool isArchived
        Date createdAt
        Date updatedAt
    }
    DAILY_RECORD {
        UUID id PK
        UUID habitId FK
        Date date
        string status
        Date recordedAt
    }
```

---

## 画面設計

### 画面一覧（MVP）

| 画面名 | ファイル名 | 主な役割 | ViewModel |
|--------|-----------|---------|-----------|
| ホーム（今日） | `TodayView.swift` | 当日の習慣リストと記録トグル | `TodayViewModel` |
| 習慣登録／編集 | `HabitFormView.swift` | 習慣の追加・編集（モーダル） | `HabitFormViewModel` |
| 習慣詳細 | `HabitDetailView.swift` | 個別習慣の連続日数・履歴ヒートマップ | `HabitDetailViewModel` |
| レポート | `ReportView.swift` | 週間／全体のレポート切替 | `ReportViewModel` |
| 設定 | `SettingsView.swift` | 各種設定・課金導線 | `SettingsViewModel` |
| 課金訴求（ペイウォール） | `PaywallView.swift` | プラン比較と購入 | `PaywallViewModel` |
| オンボーディング | `OnboardingView.swift` | 初回起動の3ステップ説明 | `OnboardingViewModel` |
| ルート | `RootView.swift` | TabView と Onboarding ゲート | `RootViewModel` |

### 画面遷移図

```mermaid
stateDiagram-v2
    [*] --> Splash
    Splash --> Onboarding: 初回起動
    Splash --> Tabs: 通常起動
    Onboarding --> Tabs: 完了
    state Tabs {
        [*] --> Today
        Today --> HabitForm: 「+」タップ／編集
        Today --> HabitDetail: カード詳細遷移
        HabitForm --> Today: 保存／キャンセル
        HabitDetail --> Today: 戻る
        Today --> Paywall: 6件目登録試行
        --
        [*] --> Report
        Report --> ShareSheet: シェア
        Report --> Paywall: 過去履歴閲覧試行（無料）
        --
        [*] --> Settings
        Settings --> Paywall: アップグレード
    }
    Paywall --> Tabs: 購入完了／キャンセル
```

### 画面詳細: ホーム（Today）

**ファイル**: `src/Daily Actions/Daily Actions/Features/Today/TodayView.swift`

**役割**: 当日の登録済み習慣を一覧表示し、各カードで記録ステータスをトグルする。アプリの中心画面。

**主要な要素**:
- ナビゲーション: `NavigationStack` + 上部に日付（"今日 5月6日 火"）
- カードリスト: 並び替え可能（編集モード時）
- 各カードの構成: ジャンルアイコン・習慣名・連続日数バッジ・ステータス円ボタン
- 右上「+」ボタン: 習慣登録への導線
- 下部: 広告バナー（無料ユーザーのみ）

**状態**:
- `@Bindable var viewModel: TodayViewModel`
- 派生状態: `viewModel.habitsWithStatus: [HabitWithTodayStatus]`

**ユーザー操作と処理**:

| 操作 | 処理 |
|------|------|
| カード短タップ | Undone↔Done をトグル。Done 時に演出再生 |
| カード長押し | コンテキストメニュー：Skip / 編集 / アーカイブ / 削除 |
| カードドラッグ（編集モード） | `sortOrder` を更新 |
| 「+」タップ | `HabitFormView` をシート表示。無料で5件登録済みなら `PaywallView` |
| カード詳細遷移 | `HabitDetailView` へ Push |

**空状態**:
- 習慣が0件の場合、「最初の習慣を登録しましょう」のCTAを中央に表示

### 画面詳細: 習慣登録／編集（HabitForm）

**ファイル**: `src/Daily Actions/Daily Actions/Features/HabitForm/HabitFormView.swift`

**役割**: 習慣の新規作成・編集・削除を1モーダルで提供する。

**主要な要素**:
- フォーム: `Form` + `Section`
  - 習慣名（`TextField`、最大30文字）
  - ジャンル（`Picker`、横スクロールでアイコン選択）
  - 所要時間（`Stepper` または `Picker`、未設定可）
  - 週目標回数（`Picker` / セグメント、1〜7）
- 編集モードのみ: 「アーカイブ」「削除」ボタン
- ナビゲーションバー: 「キャンセル」「保存」

**バリデーション**:
- 習慣名: 1〜30 文字（前後空白除去）
- 週目標回数: 必須、1〜7
- 所要時間: 任意、入力時は 1〜480

**保存ボタン非活性条件**: バリデーション NG または変更なし

### 画面詳細: 習慣詳細（HabitDetail）

**ファイル**: `src/Daily Actions/Daily Actions/Features/HabitDetail/HabitDetailView.swift`

**役割**: 個別習慣の達成傾向を確認する。

**主要な要素**:
- ヘッダー: 習慣名・ジャンル・週目標
- 現在の連続日数（streak）バッジ
- 直近30日のヒートマップ（GitHub の草風）
- 直近4週の達成率推移（折れ線）

**無料制限**: 直近1週間より前のデータは塗りつぶされた目隠し + アップグレード CTA

### 画面詳細: レポート（Report）

**ファイル**: `src/Daily Actions/Daily Actions/Features/Report/ReportView.swift`

**役割**: 週間／全体の達成状況を可視化する。

**主要な要素**:
- セグメント切替: 「週間」「全体」
- 週間タブ:
  - 全体達成率（ドーナツ）
  - 7日間ヒートマップ
  - 習慣別 進捗バー（"あと N 回でこの習慣の今週目標達成"）
  - 先週比（％ 差分）
- 全体タブ:
  - 累積 Done 数
  - 最長連続記録（streak）
  - ジャンル別の傾向（円グラフ）
  - 全体達成率（全期間 / 直近1週間）
- 右上: 共有アイコン → `ShareSheet`
- 末尾: 広告バナー（無料）

**無料制限**: 全体タブの「全期間」は無料では表示せず、「直近1週間」固定 + アップグレード CTA

### 画面詳細: 設定（Settings）

**ファイル**: `src/Daily Actions/Daily Actions/Features/Settings/SettingsView.swift`

**主要な項目**:
- アカウント / プラン状態（Free / Premium 月額 / Premium 年額）
- 「Premium にアップグレード」CTA（Free のときのみ）
- 「購入を復元」
- 通知（オン／オフ・時刻）
- 効果音 オン／オフ
- ハプティック オン／オフ
- 週の起点（日曜／月曜）
- データのエクスポート（Premium のみ。Post-MVP では非活性）
- iCloud 同期（Premium のみ。Post-MVP では非活性）
- 利用規約 / プライバシーポリシー
- バージョン情報

### 画面詳細: 課金訴求（Paywall）

**ファイル**: `src/Daily Actions/Daily Actions/Features/Paywall/PaywallView.swift`

**主要な要素**:
- 上部: ヘッダー画像 + 訴求コピー
- 機能比較表（無料 vs Premium）
- プラン選択: 月額（500円）／ 年額（4,800円・20% お得）
- 購入ボタン（StoreKit 2 経由）
- 「購入を復元」リンク
- 下部: 利用規約・プライバシーポリシーリンク（Apple 規約遵守）

**状態**:
- 購入処理中はボタンを `disabled` にしローディング表示
- 購入完了 → 自動 dismiss + ホーム画面更新

### 画面詳細: オンボーディング

**ファイル**: `src/Daily Actions/Daily Actions/Features/Onboarding/OnboardingView.swift`

**3ステップ**:
1. 「最小タップで習慣を記録」（Today UIのモック）
2. 「続いた瞬間を音と振動で楽しむ」（演出のデモ）
3. 「振り返って、続けたくなる」（レポートのスクリーン）

完了時 `UserSettings.hasCompletedOnboarding = true` を保存。

---

## コンポーネント設計

### View レイヤー

**責務**: ユーザー入力の受付、状態の表示、SwiftUI ライフサイクル管理
**禁止**: ビジネスロジック、Repository への直接アクセス

```swift
struct TodayView: View {
    @Bindable var viewModel: TodayViewModel

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.habitsWithStatus) { item in
                    HabitRow(
                        item: item,
                        onToggle: { viewModel.toggleDone(habitId: item.habit.id) },
                        onSkip: { viewModel.markSkip(habitId: item.habit.id) }
                    )
                }
                .onMove(perform: viewModel.move)
            }
            .navigationTitle(viewModel.todayTitle)
            .toolbar { ... }
            .task { await viewModel.load() }
            .sheet(item: $viewModel.editingHabitId) { id in
                HabitFormView(viewModel: .init(habitId: id))
            }
        }
    }
}
```

### ViewModel レイヤー

**責務**: View の状態保持、ユースケースの呼び出し、ドメイン結果の View 向け変換
**禁止**: SwiftUI への依存（`import SwiftUI` 不可）、Repository への直接アクセス（Service 経由）

```swift
import Observation

@MainActor
@Observable
final class TodayViewModel {
    private(set) var habitsWithStatus: [HabitWithTodayStatus] = []
    var editingHabitId: UUID?
    var paywallTrigger: PaywallTrigger?
    private(set) var errorMessage: String?

    private let habitService: HabitServiceProtocol
    private let recordService: RecordServiceProtocol
    private let feedbackService: FeedbackServiceProtocol

    init(
        habitService: HabitServiceProtocol,
        recordService: RecordServiceProtocol,
        feedbackService: FeedbackServiceProtocol
    ) { ... }

    func load() async {
        do {
            habitsWithStatus = try await habitService.fetchTodayList()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleDone(habitId: UUID) {
        Task {
            let result = try await recordService.toggleDone(habitId: habitId, date: .today)
            // 連続演出のレベルを判定して演出を再生
            await feedbackService.play(level: result.feedbackLevel)
            await load()
        }
    }
}
```

### Service / UseCase レイヤー

**責務**: ドメインロジック（連続判定、目標達成判定、課金制限）、Repository の調整、外部 SDK ラップ

主要 Service:

| プロトコル | 役割 |
|-----------|------|
| `HabitServiceProtocol` | 習慣の CRUD、当日リスト取得、並び替え、アーカイブ |
| `RecordServiceProtocol` | Done/Skip/Undone トグル、連続判定、演出レベル判定 |
| `ReportServiceProtocol` | 週間／全体レポートの集計 |
| `FeedbackServiceProtocol` | サウンド + ハプティックの演出再生 |
| `EntitlementServiceProtocol` | 課金状態の取得・購入・復元 |
| `AdServiceProtocol` | バナー広告のロード・表示制御 |
| `NotificationServiceProtocol` | デイリーリマインダーの登録・取り消し |
| `ShareServiceProtocol` | レポート画像生成・Share Sheet 起動 |

```swift
protocol RecordServiceProtocol {
    func toggleDone(habitId: UUID, date: Date) async throws -> ToggleResult
    func markSkip(habitId: UUID, date: Date) async throws
    func markUndone(habitId: UUID, date: Date) async throws
}

struct ToggleResult {
    let newStatus: RecordStatus
    let feedbackLevel: FeedbackLevel
    let currentStreak: Int
    let weeklyTargetReachedJustNow: Bool
}

enum FeedbackLevel {
    case none           // Undone 化など、演出なし
    case base           // 通常 Done
    case streak2        // 2日連続成立
    case streak5OrMore  // 5日以上連続
    case weeklyAchieved // 当週の目標回数を達成
}
```

### Repository レイヤー

**責務**: SwiftData / UserDefaults / Keychain への入出力。ビジネスロジック禁止。

```swift
protocol HabitRepositoryProtocol {
    func findAll(includeArchived: Bool) async throws -> [Habit]
    func findById(_ id: UUID) async throws -> Habit?
    func save(_ habit: Habit) async throws
    func delete(id: UUID) async throws
    func updateSortOrders(_ orderedIds: [UUID]) async throws
}

protocol DailyRecordRepositoryProtocol {
    func find(habitId: UUID, date: Date) async throws -> DailyRecord?
    func findInRange(habitId: UUID?, start: Date, end: Date) async throws -> [DailyRecord]
    func upsert(habitId: UUID, date: Date, status: RecordStatus) async throws
    func delete(habitId: UUID, date: Date) async throws
}

protocol UserSettingsRepositoryProtocol {
    func load() -> UserSettings
    func save(_ settings: UserSettings)
}

protocol EntitlementRepositoryProtocol {
    func load() -> EntitlementStatus
    func save(_ status: EntitlementStatus)
}
```

---

## ユースケース図

### UC-01: 習慣を Done で記録する（最重要）

```mermaid
sequenceDiagram
    participant U as User
    participant V as TodayView
    participant VM as TodayViewModel
    participant RS as RecordService
    participant DR as DailyRecordRepository
    participant HR as HabitRepository
    participant FS as FeedbackService

    U->>V: カードをタップ
    V->>VM: toggleDone(habitId)
    VM->>RS: toggleDone(habitId, today)
    RS->>DR: find(habitId, today)
    DR-->>RS: nil（未記録）
    RS->>DR: upsert(habitId, today, .done)
    RS->>DR: find(habitId, yesterday)
    DR-->>RS: yesterdayRecord
    RS->>DR: findInRange(habitId, weekStart, today)
    DR-->>RS: weekRecords
    RS->>HR: findById(habitId)
    HR-->>RS: habit
    RS->>RS: 連続日数 / 演出レベル判定
    RS-->>VM: ToggleResult(.done, .streak2, streak: 2, weeklyAchieved: false)
    VM->>FS: play(level: .streak2)
    FS-->>U: 効果音 + ハプティック
    VM->>VM: 状態更新
    VM-->>V: 再描画
```

**フロー説明**:
1. ユーザーがホーム画面のカードをタップ
2. ViewModel が RecordService に対し当日の Done トグルを依頼
3. RecordService が当日のレコードを Upsert し、前日と当週の状態から演出レベルを判定
4. ViewModel が FeedbackService に演出再生を依頼
5. 当該カードのステータス更新を View に反映

### UC-02: 習慣を新規登録する

```mermaid
sequenceDiagram
    participant U as User
    participant V as HabitFormView
    participant VM as HabitFormViewModel
    participant HS as HabitService
    participant ES as EntitlementService
    participant HR as HabitRepository

    U->>V: フォーム入力 → 「保存」
    V->>VM: save()
    VM->>VM: バリデーション
    VM->>HS: create(data)
    HS->>ES: currentStatus()
    ES-->>HS: free
    HS->>HR: findAll(includeArchived: false)
    HR-->>HS: 5件
    HS-->>VM: throw .freeLimitExceeded
    VM-->>V: ペイウォール表示要求
```

無料5件未満の場合は `HR.save(habit)` を実行し正常終了。

### UC-03: レポートをシェアする

```mermaid
sequenceDiagram
    participant U as User
    participant V as ReportView
    participant VM as ReportViewModel
    participant SS as ShareService

    U->>V: 共有ボタンをタップ
    V->>VM: share(period: .thisWeek)
    VM->>SS: generateImage(reportData)
    SS-->>VM: UIImage
    VM->>SS: presentShareSheet(image)
    SS-->>U: iOS Share Sheet 表示
```

### UC-04: 月額プラン購入

```mermaid
sequenceDiagram
    participant U as User
    participant V as PaywallView
    participant VM as PaywallViewModel
    participant ES as EntitlementService
    participant SK as StoreKit 2
    participant ER as EntitlementRepository

    U->>V: 「月額プランを購入」
    V->>VM: purchase(.premiumMonthly)
    VM->>ES: purchase(.premiumMonthly)
    ES->>SK: Product.purchase()
    SK-->>ES: Transaction（verified）
    ES->>SK: transaction.finish()
    ES->>ER: save(EntitlementStatus(active, premiumMonthly, ...))
    ES-->>VM: success
    VM-->>V: dismiss
```

---

## アルゴリズム設計

### A-01: 連続日数（Streak）の算出

**目的**: 演出レベル判定とレポート表示で使用する。習慣単位に「直近で連続して Done だった日数」を算出する。

**定義**:
- 「連続」とは、ある習慣について、当該日から過去に向けて連続して `Done` レコードが存在する日数。
- `Skip` は連続を**中断しない**（連続は維持される）。ただし連続日数の値は加算しない。
- `Undone`（レコード未作成）が出現した時点で連続終了。

**疑似コード**:
```
function currentStreak(habit, today):
    streak = 0
    cursor = today
    while true:
        record = find(habit, cursor)
        if record == nil:
            return streak                  # Undone：終了
        if record.status == .done:
            streak += 1
        # .skip の場合は streak を加算しないが、cursor を1日戻して継続
        cursor = cursor - 1.day
```

**Swift 実装イメージ**:
```swift
struct StreakCalculator {
    func currentStreak(records: [DailyRecord], today: Date, calendar: Calendar) -> Int {
        var streak = 0
        var cursor = calendar.startOfDay(for: today)
        let map: [Date: RecordStatus] = Dictionary(uniqueKeysWithValues:
            records.map { (calendar.startOfDay(for: $0.date), $0.status) })

        while let status = map[cursor] {
            if status == .done { streak += 1 }
            // .skip は continue（streak 加算なし）
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor)!
        }
        return streak
    }
}
```

### A-02: 演出レベル判定

**入力**: 当日 Done に切り替えた瞬間の `Habit`、当日記録、前日記録、当週レコード一覧、`weeklyTargetCount`

**出力**: `FeedbackLevel`（base / streak2 / streak5OrMore / weeklyAchieved）

**判定順序**（優先度高い順、最初にマッチしたものを採用）:
1. **`weeklyAchieved`**: 当週の Done 件数が今回の操作で初めて `weeklyTargetCount` に到達
2. **`streak5OrMore`**: 当日含む連続 Done 日数 ≥ 5
3. **`streak2`**: 前日も Done（連続成立、当日含み連続日数 ≥ 2 かつ < 5）
4. **`base`**: 上記いずれにも該当しない通常 Done

```swift
func determineFeedbackLevel(
    habit: Habit,
    todayWasUndoneBefore: Bool,
    yesterdayStatus: RecordStatus?,
    weekDoneCountAfterThisToggle: Int,
    streakIncludingToday: Int
) -> FeedbackLevel {
    guard todayWasUndoneBefore else { return .none } // Done → Undone のような巻き戻しは演出なし

    if weekDoneCountAfterThisToggle == habit.weeklyTargetCount {
        return .weeklyAchieved
    }
    if streakIncludingToday >= 5 {
        return .streak5OrMore
    }
    if yesterdayStatus == .done && streakIncludingToday >= 2 {
        return .streak2
    }
    return .base
}
```

**注意点**:
- 既に当日 Done 済の状態で再タップ（→ Undone へ巻き戻し）した場合は `.none`（演出なし）
- 当日 Skip → Done への切り替えも `Done への新規記録` として演出対象
- `weeklyAchieved` は週内で1回のみ発火させる必要があるため、判定時には「今回の操作で初めて達成したか」をチェックする

### A-03: 週間達成率の集計

**目的**: レポート画面の数値計算

**定義**:
- 期間: 当週（`weekStartDay` で決まる）の月〜日 / 日〜土の7日間
- 全体達成率 = `Σ (各習慣の Done 件数 / weeklyTargetCount を 0..1 でクリップ) / 習慣数 × 100`
- 習慣別進捗 = `当週Done件数 / weeklyTargetCount × 100`（100% 上限）

```swift
struct WeeklyProgressCalculator {
    struct HabitProgress {
        let habit: Habit
        let doneCount: Int
        let targetCount: Int
        var ratio: Double { min(Double(doneCount) / Double(targetCount), 1.0) }
        var remaining: Int { max(targetCount - doneCount, 0) }
    }

    func compute(habits: [Habit], records: [DailyRecord], weekRange: Range<Date>) -> [HabitProgress] {
        habits.map { habit in
            let count = records.filter { $0.habit?.id == habit.id && weekRange.contains($0.date) && $0.status == .done }.count
            return HabitProgress(habit: habit, doneCount: count, targetCount: habit.weeklyTargetCount)
        }
    }

    func overallRatio(_ progresses: [HabitProgress]) -> Double {
        guard !progresses.isEmpty else { return 0 }
        let sum = progresses.reduce(0.0) { $0 + $1.ratio }
        return sum / Double(progresses.count)
    }
}
```

### A-04: 日付正規化

**目的**: タイムゾーン跨ぎ・夏時間でも一意な「その日」を表現する

- すべての `date` は `Calendar.current.startOfDay(for:)` で 00:00 に丸める
- レコード保存時、検索時の双方で同じルールで正規化する
- ユーザーがタイムゾーンを跨いで移動した場合の扱い: MVP では端末の現在のタイムゾーンを正とする（同一レコードが複製される可能性は許容）

---

## UI 設計

### デザイントークン

| トークン | 値 / 設定 |
|---------|----------|
| アクセントカラー | Asset Catalog `AccentColor`（Light/Dark 両対応） |
| ジャンル別カラー | Asset Catalog `Genre[Genre名]` で6色定義 |
| 余白 | 4 / 8 / 12 / 16 / 24 / 32 の倍数 |
| 角丸 | カード 12pt、ボタン 10pt |
| フォント | Dynamic Type ベース（`.body`, `.title2`, `.caption` ほか） |
| アイコン | SF Symbols を基本 |

### 主要コンポーネント

| コンポーネント | 用途 |
|--------------|------|
| `HabitRow` | ホーム画面の習慣カード |
| `StatusToggleButton` | Undone/Done/Skip の円形トグル |
| `StreakBadge` | 連続日数表示 |
| `WeeklyHeatmapView` | 7日ヒートマップ |
| `MonthlyHeatmapView` | 30日ヒートマップ |
| `EmptyStateView` | 空状態（習慣0件など） |
| `BannerAdView` | AdMob バナーをラップ |
| `PaywallCTAView` | 制限到達時の課金導線カード |
| `CelebrationView` | 連続達成・週達成のオーバーレイ演出 |

### アクセシビリティ

- すべての操作要素に `accessibilityLabel`、必要に応じて `accessibilityHint` を付与
- カードのトグル操作: `accessibilityValue` で「未達成／達成済／スキップ」を読み上げ
- カラーだけに依存しない（チェックマーク等の形状でも判別可能）
- Dynamic Type: 最大 XXL でもレイアウト崩れなし
- VoiceOver: 演出再生時もフォーカスをロストしない

### ローカライゼーション

- MVP は日本語のみ。`Localizable.strings` に文言を集約し、英語追加時に差し替え可能な構造にする

---

## ファイル構造

```
src/Daily Actions/Daily Actions/
├── App/
│   ├── Daily_ActionsApp.swift      // @main、ModelContainer 注入
│   └── RootView.swift               // TabView + Onboarding ゲート
├── Features/
│   ├── Today/
│   │   ├── TodayView.swift
│   │   ├── TodayViewModel.swift
│   │   └── Components/
│   │       ├── HabitRow.swift
│   │       └── StatusToggleButton.swift
│   ├── HabitForm/
│   │   ├── HabitFormView.swift
│   │   └── HabitFormViewModel.swift
│   ├── HabitDetail/
│   │   ├── HabitDetailView.swift
│   │   └── HabitDetailViewModel.swift
│   ├── Report/
│   │   ├── ReportView.swift
│   │   ├── ReportViewModel.swift
│   │   └── Components/
│   │       ├── WeeklyHeatmapView.swift
│   │       └── MonthlyHeatmapView.swift
│   ├── Settings/
│   │   ├── SettingsView.swift
│   │   └── SettingsViewModel.swift
│   ├── Paywall/
│   │   ├── PaywallView.swift
│   │   └── PaywallViewModel.swift
│   └── Onboarding/
│       ├── OnboardingView.swift
│       └── OnboardingViewModel.swift
├── Core/
│   ├── Models/
│   │   ├── Habit.swift
│   │   ├── DailyRecord.swift
│   │   ├── HabitGenre.swift
│   │   ├── RecordStatus.swift
│   │   ├── UserSettings.swift
│   │   └── EntitlementStatus.swift
│   ├── Services/
│   │   ├── HabitService.swift
│   │   ├── RecordService.swift
│   │   ├── ReportService.swift
│   │   ├── FeedbackService.swift
│   │   ├── EntitlementService.swift
│   │   ├── AdService.swift
│   │   ├── NotificationService.swift
│   │   └── ShareService.swift
│   ├── Repositories/
│   │   ├── HabitRepository.swift
│   │   ├── DailyRecordRepository.swift
│   │   ├── UserSettingsRepository.swift
│   │   └── EntitlementRepository.swift
│   └── Domain/
│       ├── StreakCalculator.swift
│       ├── FeedbackLevelDeterminer.swift
│       └── WeeklyProgressCalculator.swift
├── Shared/
│   ├── Components/                  // 再利用可能 UI（EmptyState, BannerAd 等）
│   ├── Extensions/                  // Date+, Calendar+, Color+ 等
│   └── Theme/
└── Resources/
    ├── Assets.xcassets/
    │   ├── AccentColor.colorset
    │   ├── GenreHealth.colorset
    │   └── ...
    ├── Sounds/
    │   ├── done_base.caf
    │   ├── done_streak2.caf
    │   ├── done_streak5.caf
    │   └── done_weekly.caf
    └── Localizable.strings
```

> 詳細なディレクトリ規約は `docs/repository-structure.md` で別途定義する。

---

## パフォーマンス最適化

- **習慣リスト描画**: SwiftData の `@Query` を `TodayViewModel` 経由で利用し、変更差分のみで再描画
- **演出再生**: `AVAudioPlayer` を Service 起動時にプリロードし、初回再生のレイテンシを削減
- **広告ロード**: アプリ起動直後にプリロード、画面表示時はキャッシュから即時表示
- **レポート集計**: 1日に1回、当日 Done 数を集計値として `UserDefaults` にキャッシュ。詳細値はオンデマンド計算
- **画像レンダリング**: シェア画像は `ImageRenderer` で生成。生成は非同期スレッドで実施し、UI ブロックを防ぐ

---

## セキュリティ考慮事項

| 観点 | 対策 |
|------|------|
| 課金の改ざん耐性 | StoreKit 2 の `Transaction.verified` を必須チェック。Keychain に永続化 |
| ATS | 例外設定なし（HTTPS 強制） |
| 広告SDKの権限 | ATT プロンプトを初回起動時に表示、ユーザーが拒否した場合は IDFA 取得しない |
| ログ・分析 | 個人特定可能な情報をログに含めない。エラーログは `os.log` の `.private` を活用 |
| データ保護 | デフォルトのファイル保護クラス（`completeUntilFirstUserAuthentication`）を使用 |

---

## エラーハンドリング

### エラー型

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

### エラー分類と処理

| 種別 | Swift 型 | 処理 | UI 表示 |
|------|---------|------|---------|
| バリデーション | `.validation` | フィールド単位でハイライト | エラーメッセージをフォーム下に表示 |
| 無料制限超過 | `.freeLimitExceeded` | 課金画面遷移 | 課金訴求モーダル |
| 永続化失敗 | `.storage` | リトライ可能なら再試行 | アラート + リトライボタン |
| 購入失敗 | `.purchase` | 復元誘導 | アラート |
| 購入キャンセル | `.purchaseCancelled` | サイレント（ログのみ） | 表示なし |
| 広告ロード失敗 | `.adLoadFailed` | 何度かリトライ後、レイアウトを縮小 | 表示なし |
| 想定外 | `.unknown` | クラッシュレポート送信、ユーザーには汎用メッセージ | 「予期しないエラー」アラート |

---

## テスト戦略

### ユニットテスト（XCTest）

優先度高:
- `StreakCalculator` … 連続判定（Skip 跨ぎ、空白、未来日付）
- `FeedbackLevelDeterminer` … 演出レベル判定（4種 × 境界条件）
- `WeeklyProgressCalculator` … 週起点の境界、上限クリップ
- `RecordService.toggleDone` … upsert ロジック、`ToggleResult` の正しさ
- `HabitService.create` … 無料制限の throw、編集モードでの上書き
- `EntitlementService` … StoreKit 2 のモックでのプラン状態遷移

### 統合テスト

- SwiftData の in-memory `ModelContainer` を使った Repository テスト
- StoreKit 2 のテスト構成（`StoreKitTest`）でサブスクのライフサイクル

### スナップショットテスト（任意）

- 主要 SwiftUI View（`HabitRow`、`WeeklyHeatmapView`、`PaywallView`）の描画結果

### UI テスト（XCTest UI Testing）

- ハッピーパス: 起動 → オンボーディング完了 → 習慣登録 → Done 記録
- 課金導線: 6件目登録試行 → ペイウォール表示
- レポート表示: 週間タブ切替 → シェアボタン押下 → ShareSheet 起動を確認
- 設定: 週起点を変更 → 週間レポートが反映されること

### カバレッジ目標

- Service / Repository / Domain ロジック: **80% 以上**
- ViewModel: **60% 以上**
- View: 必須としない（スナップショットで補完）
