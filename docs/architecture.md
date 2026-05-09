# 技術仕様書 (Architecture Design Document)

> 本書は `docs/product-requirements.md` および `docs/functional-design.md` で定義された要件・設計を、技術スタック・レイヤー構造・運用方針として確定するためのドキュメントである。

## 対応プラットフォーム

| 項目 | 内容 |
|------|------|
| 対応OS | iOS 17 以上 |
| 対応デバイス | iPhone（メイン） / iPad（Universal アプリ。専用最適化は Post-MVP） |
| 画面向き | iPhone: Portrait / iPad: Portrait + Landscape |
| ダークモード | 対応（システム設定追従） |
| ローカライゼーション | 日本語（MVP）/ 英語は Post-MVP |
| 配信形態 | App Store（無料・課金は StoreKit 2） |

## テクノロジースタック

### 言語・ランタイム

| 技術 | バージョン | 備考 |
|------|-----------|------|
| Swift | 5.10+ | Macro / Observation 等の最新機能を利用 |
| Xcode | 15.4+ | iOS 17 SDK 同梱、Swift 5.10 サポート |
| 最低 iOS デプロイメントターゲット | iOS 17.0 | SwiftData 安定版・WidgetKit Interactivity を利用するため |

### UI / フレームワーク

| 技術 | バージョン | 用途 | 選定理由 |
|------|-----------|------|----------|
| SwiftUI | iOS 17+ | UI 構築全般 | 宣言的UI、`@Observable`、`NavigationStack`、`Charts` 等の最新コンポーネントを最速で利用できる |
| Observation (`@Observable`) | iOS 17+ | ViewModel の状態管理 | `ObservableObject` より再描画粒度が細かく、書き味が良い |
| Swift Concurrency (async/await) | iOS 15+ | 非同期処理 | Combine より読みやすく、SwiftData / StoreKit 2 と親和性が高い |
| Swift Charts | iOS 16+ | レポートのグラフ | Apple 純正、宣言的に折れ線・棒・ヒートマップを描画できる |
| WidgetKit | iOS 17+ | ウィジェット（Post-MVP） | AppIntent ベースのインタラクティブウィジェットが iOS 17+ 必須 |
| UIKit | 必要に応じて | UIViewRepresentable で AdMob バナーをラップ | SwiftUI のみではバナー組込みが不可 |

### データ永続化

| 技術 | 用途 | 選定理由 |
|------|------|----------|
| SwiftData | `Habit` / `DailyRecord` 等の構造化データ | SwiftUI / `@Model` との統合性が高く、CloudKit 同期も Post-MVP で容易 |
| UserDefaults | `UserSettings`（週起点・効果音設定など） | 軽量な KV、変更頻度が低い設定に最適 |
| Keychain (Security framework) | StoreKit 2 のレシート、課金状態 | 機密性が必要な情報の標準保管先 |

### 主要ライブラリ (Swift Package Manager)

| ライブラリ | バージョン方針 | 用途 | 選定理由 |
|-----------|--------------|------|----------|
| Google Mobile Ads SDK | `from: "11.0.0"` | バナー広告 | 国内市場のフィルレートと収益性、ドキュメントの厚さ |
| swift-collections | `from: "1.1.0"` | `OrderedDictionary` 等 | 並び替え・ヒートマップ集計で使用予定。Apple 公式 |

> **方針**:
> - StoreKit 2、Core Haptics、AVFoundation、UserNotifications はシステムフレームワークなのでSPM対象外。
> - 課金収益性検証ツール（RevenueCat 等）は MVP では導入せず、StoreKit 2 単体で運用。Post-MVP で要否を判断。
> - Crashlytics 等のクラッシュレポートも MVP では Xcode Organizer のみとし、Post-MVP で必要に応じて追加。

### 開発ツール

| 技術 | バージョン方針 | 用途 | 選定理由 |
|------|--------------|------|----------|
| SwiftLint | `from: "0.55.0"`（SPM プラグイン） | リント | 業界標準、ルールの細かい設定が可能 |
| swift-format | `from: "510.1.0"` | フォーマット | Apple 公式、`.swift-format` で設定共有可 |

> Fastlane は MVP では導入せず、`xcodebuild` と App Store Connect Web を直接利用。
> 配信が定常化したら Fastlane / Xcode Cloud の導入を Post-MVP で再検討。

---

## アーキテクチャパターン

### 採用パターン: MVVM + Repository（プロトコル指向 DI）

```
┌──────────────────────────────────────────────┐
│  View (SwiftUI)                              │ ← ユーザー入力、状態の表示
├──────────────────────────────────────────────┤
│  ViewModel (`@Observable`, `@MainActor`)     │ ← View の状態保持、ユースケース呼び出し
├──────────────────────────────────────────────┤
│  Service / UseCase                           │ ← ドメインロジック、外部 SDK 抽象化
├──────────────────────────────────────────────┤
│  Repository                                  │ ← データソース I/O 抽象化
├──────────────────────────────────────────────┤
│  Data Source                                 │ ← SwiftData / UserDefaults / Keychain / SDK
└──────────────────────────────────────────────┘
```

#### 依存方向ルール

- 上位レイヤーは**プロトコル経由**で下位レイヤーを参照する（具象に依存しない）
- 下位レイヤーから上位レイヤーへの参照は禁止（コンパイル時に守られるよう、モジュール構成と import ルールで制約）
- View → ViewModel → Service → Repository → Data Source の一方向

#### View

- **責務**: 状態の表示、ユーザー入力の受付、SwiftUI ライフサイクル管理（`onAppear`, `task` 等）
- **許可**: ViewModel への参照、Shared コンポーネントの利用
- **禁止**: Service / Repository への直接アクセス、ビジネスロジック

#### ViewModel

- **責務**: View の状態保持、Service の呼び出し、結果の View 向け整形
- **許可**: Service プロトコルの呼び出し、`Observation` の状態公開
- **禁止**: SwiftUI / UIKit の import、Repository への直接アクセス

#### Service / UseCase

- **責務**: ドメインロジック（連続判定、無料制限判定、演出レベル判定）、外部 SDK のラップ
- **許可**: Repository プロトコルの呼び出し、システム SDK（StoreKit 2 / AdMob / AVFoundation 等）の操作
- **禁止**: View / ViewModel への依存

#### Repository

- **責務**: SwiftData / UserDefaults / Keychain への入出力。クエリと永続化に閉じた処理のみ
- **許可**: Data Source の呼び出し
- **禁止**: ビジネスルールの実装、複数 Repository を跨ぐ調整（それは Service の責務）

### 状態管理の選択基準

| 状態のスコープ | 採用 | 例 |
|--------------|------|-----|
| View 内のローカル状態 | `@State` | フォーム入力中の文字、シートの開閉 |
| 親 → 子の状態受け渡し | `@Binding` | 子コンポーネントへのトグル状態 |
| 画面の ViewModel | `@Bindable` + `@Observable` | `TodayViewModel`, `ReportViewModel` |
| アプリ全体の共有状態 | `@Environment` 経由のサービスコンテナ | `AppContainer`（後述） |

> `@Observable`（Observation マクロ）を採用し、`ObservableObject` / `@Published` は使用しない。

### 並行処理方針

- ViewModel は `@MainActor` を明示
- ドメインロジック（`StreakCalculator` 等）は `struct` の純粋関数として実装し、Actor 隔離不要
- 長時間処理は `Task { ... }` でバックグラウンド起動し、UI 更新は `@MainActor` 上で行う
- 検索や入力反応のような連続発火が起きうる処理は、ViewModel に `Task` ハンドルを保持して直前操作をキャンセル

### DI 戦略

- 各 Service / Repository はプロトコルとして定義し、ViewModel のイニシャライザで注入する
- アプリ起動時に `AppContainer` で具象実装を組み立て、`@Environment(\.container)` で全 View に提供
- テスト時は `AppContainer` をモック組成に差し替え

```swift
struct AppContainer {
    let habitService: HabitServiceProtocol
    let recordService: RecordServiceProtocol
    let reportService: ReportServiceProtocol
    let feedbackService: FeedbackServiceProtocol
    let entitlementService: EntitlementServiceProtocol
    let adService: AdServiceProtocol
    let notificationService: NotificationServiceProtocol
    let shareService: ShareServiceProtocol
    let settingsRepository: UserSettingsRepositoryProtocol

    static func makeProduction(modelContainer: ModelContainer) -> AppContainer { ... }
    static func makePreview() -> AppContainer { ... }   // SwiftUI Preview 用
    static func makeTest() -> AppContainer { ... }      // XCTest 用
}

private struct AppContainerKey: EnvironmentKey {
    static let defaultValue: AppContainer = .makePreview()
}

extension EnvironmentValues {
    var container: AppContainer {
        get { self[AppContainerKey.self] }
        set { self[AppContainerKey.self] = newValue }
    }
}
```

---

## モジュール分割戦略

### MVP は単一 Xcode App ターゲットで開始

理由:
- 規模が小さく（画面 7、ドメインモデル 2 種）、Swift Package で物理分割するメリットが現時点で薄い
- ビルド時間の問題が顕在化していないため、初期コストを払う必要がない

### 論理的なモジュール構成（フォルダ分割）

| 論理モジュール | 役割 | 公開対象 |
|--------------|------|---------|
| `App/` | エントリポイント、`AppContainer`、Routing | `@main App`、`RootView` |
| `Features/` | 機能単位の View / ViewModel | View 型と ViewModel のイニシャライザ |
| `Core/Models/` | ドメインモデル（`Habit`, `DailyRecord` ほか） | 全レイヤー共通 |
| `Core/Services/` | Service プロトコル + 実装 | プロトコル中心 |
| `Core/Repositories/` | Repository プロトコル + 実装 | プロトコル中心 |
| `Core/Domain/` | 純粋ドメインロジック（`StreakCalculator` 等） | struct 関数として公開 |
| `Shared/` | 共通 View、Extensions、Theme | 横断利用 |
| `Resources/` | Assets、Sounds、Localizable | リソース |

### 将来的な物理分割の判断基準

以下の閾値を超えたら Swift Package による分割を検討:
- ビルド時間: フルビルドで 60 秒以上
- ファイル数: 総 Swift ファイルが 200 を超える
- Feature 数: 10 以上の独立機能

### Widget 拡張ターゲット（Post-MVP）

- `Daily ActionsWidget` ターゲットを追加
- App Group `group.com.[organization].dailyactions` で SwiftData ストアを共有
- `WidgetKit` + `AppIntent` でインタラクティブウィジェットを実装

---

## データ永続化戦略

### ストレージマトリクス

| データ種別 | ストレージ | フォーマット | 理由 |
|-----------|----------|-------------|------|
| `Habit` / `DailyRecord` | SwiftData | DB | 関連を持つ・将来 CloudKit 同期 |
| `UserSettings` | UserDefaults | JSON エンコード | 軽量、変更頻度が低い |
| `EntitlementStatus` | Keychain（プライマリ） + UserDefaults（高速読みキャッシュ） | JSON エンコード | 改ざん耐性確保。読み込み時のレイテンシ削減のため二重持ち |
| StoreKit トランザクション | Keychain（StoreKit 2 が自動管理） | バイナリ | Apple 標準 |
| 効果音ファイル | Bundle 同梱 (`.caf`) | バイナリ | 起動時に同梱、ネットワーク不要 |
| シェア用画像（一時） | `FileManager.default.temporaryDirectory` | PNG | 一時ファイル、ShareSheet 完了後削除 |

### SwiftData の `ModelContainer` 構成

```swift
let schema = Schema([Habit.self, DailyRecord.self])
let configuration = ModelConfiguration(
    schema: schema,
    isStoredInMemoryOnly: false,
    cloudKitDatabase: .none      // MVP は無効、Post-MVP で .private に
)
let container = try ModelContainer(for: schema, configurations: [configuration])
```

### マイグレーション戦略

- **MVP では Lightweight Migration 相当のスキーマ進化のみ許容**（フィールド追加など）
- 破壊的変更が発生する場合は `VersionedSchema` + `SchemaMigrationPlan` を導入
- スキーマバージョン番号を `UserDefaults` に `schemaVersion` として保持し、起動時に確認
- 重大な不整合検知時は、ユーザーに通知のうえ初期化フローへ誘導

### バックアップ戦略

- SwiftData ストアは Documents/ ではなく Application Support/ 配下に配置（iCloud バックアップ対象）
- 一時ファイル（シェア画像）は Caches/Temporary に配置（バックアップ対象外）
- iCloud 同期は Post-MVP（F-11）で `cloudKitDatabase: .private(...)` に切替

---

## ネットワーク層

MVP ではバックエンド API を持たない。外部通信は以下の経路に限定する:

| 経路 | 内容 | 制御 |
|------|------|------|
| StoreKit 2 | 課金トランザクション（Apple サーバ） | Apple SDK 内で完結 |
| Google Mobile Ads SDK | 広告配信 | SDK 内で完結 |
| App Tracking Transparency | IDFA 取得同意 | OS 標準ダイアログ |

将来的に独自 API を追加する場合の方針:
- `URLSession` + `async/await` を基本
- HTTPS 強制（ATS 例外を作らない）
- ドメインエラーへの変換層を Service レイヤーに用意
- 認証は Sign in with Apple を第一候補

---

## パフォーマンス要件

### 起動・遷移

| 操作 | 目標 | 測定環境・方法 |
|------|------|--------------|
| コールドスタート | **2 秒以内** | iPhone 13 / iOS 17 / バッテリー50%以上 / Instruments App Launch |
| Today 画面の初回描画 | 100 件のデータで **300ms 以内** | Signpost で `task` 開始 → 描画完了 |
| Done トグルの UI 反応 | **100ms 以内** | Signpost で tap → 描画反映 |
| 演出（音 + 振動）開始 | tap から **150ms 以内** | Signpost で計測 |
| レポート初回描画 | 365日 × 5習慣で **500ms 以内** | Instruments の Time Profiler |
| リストスクロール | 100 件で 60fps 維持 | Instruments の Animation Hitches |

### リソース使用量

| リソース | 上限 | 理由 |
|---------|------|------|
| メモリ（通常時） | **80 MB 以下** | バックグラウンドキル耐性確保 |
| メモリ（広告ロード時） | **150 MB 以下** | AdMob 含めても許容範囲 |
| バッテリー（1日通常使用） | **2% 以下** | 通知 + 軽い記録操作のみのため |
| アプリサイズ | **30 MB 以下**（IPA） | サウンドファイルを含めても収まる想定 |

### パフォーマンス確保のテクニック

- `@Observable` による細粒度な再描画
- リスト描画は `LazyVStack` / `List` で遅延評価
- 広告は起動時にプリロード、画面表示時はキャッシュから即時反映
- 効果音は Service 起動時に `AVAudioPlayer.prepareToPlay()` 済みで保持
- レポート集計は当日のスナップショット値を `UserDefaults` にキャッシュ

---

## セキュリティ

### データ保護

| 観点 | 対策 |
|------|------|
| 機密情報 | StoreKit 2 のレシート・購入状態を **Keychain** に保存 |
| 通信 | HTTPS 強制（ATS 例外なし）、SDK が要求する例外も追加しない |
| 入力検証 | Service レイヤーに `Validator` を集約。View 直下では行わない |
| ファイル保護 | デフォルトの `completeUntilFirstUserAuthentication` を採用 |
| ログ出力 | `os.Logger` を使用し、個人情報・レシートは `.private` 修飾子で抑制 |

### App Privacy（Nutrition Label）

App Store Connect で開示する収集データ:

| データ種別 | 用途 | リンク |
|-----------|------|-------|
| 利用状況データ（記録イベント数等） | プロダクト改善 | App と連携しない |
| 診断データ（クラッシュ） | 不具合修正 | App と連携しない |
| 識別子（IDFA） | 広告配信（ユーザーが ATT で許可した場合のみ） | App と連携する |

### `Info.plist` の必須エントリ

| キー | 値 / 内容 |
|------|----------|
| `NSUserTrackingUsageDescription` | 「広告のパーソナライズに利用します。許可しない場合も基本機能は変わりません。」 |
| `GADApplicationIdentifier` | AdMob のアプリ ID（本番／開発で切替） |
| `SKAdNetworkItems` | AdMob が指定する SKAdNetwork ID 一覧 |
| `NSUserNotificationsUsageDescription` | （iOS 12+ では不要、`UNUserNotificationCenter.requestAuthorization` で代替） |

### ATT（App Tracking Transparency）

- 初回起動の Onboarding 完了直後に表示
- 拒否された場合: IDFA を取得せず、AdMob は非パーソナライズ広告でリクエスト
- ステータスは `UserSettings.hasShownATTPrompt` で再表示を抑止

### 認証・認可

- MVP では **認証なし**（端末ローカル完結）
- iCloud 同期導入時（F-11）に Apple ID（CloudKit）経由で識別

---

## アクセシビリティ要件

| 観点 | 対応内容 |
|------|---------|
| VoiceOver | 全インタラクティブ要素に `accessibilityLabel`、必要に応じて `accessibilityHint` を付与 |
| Dynamic Type | 最大 XXL までレイアウト崩れがないこと |
| カラーコントラスト | WCAG AA（4.5:1）を目安、ジャンルカラーは Light/Dark 双方で確保 |
| ダークモード | 全画面対応 |
| 触覚フィードバック | Core Haptics で軽め〜中程度の `UIImpactFeedbackGenerator` を使用 |
| カラーのみへの依存禁止 | チェックマーク等の形状でも判別可能にする |

---

## ローカライゼーション要件

| 観点 | 対応内容 |
|------|---------|
| 対応言語（MVP） | 日本語 |
| 対応言語（Post-MVP） | 英語 |
| 文字列管理 | `String Catalog` (`Localizable.xcstrings`) を採用（Xcode 15+ の標準） |
| 日付・通貨 | `Foundation` のロケール対応 API（`Date.FormatStyle`、`Decimal.FormatStyle` 等）を使用 |
| 価格表示 | StoreKit 2 の `displayPrice` をそのまま表示（ロケール自動対応） |

---

## スケーラビリティ設計

### データ増加への対応

- 想定上限: 1ユーザーあたり **10,000 件の DailyRecord**（10年分相当）
- SwiftData の `@Query` で `predicate` + `sortBy` を使い必要最小限のデータのみ取得
- レポート集計は当日の値をキャッシュし、週・全体の再計算は遷移時のみ
- ヒートマップは表示範囲（30日 / 1週間）に閉じたクエリで描画

### 機能拡張性

- 新しい Feature は `Features/[FeatureName]/` 配下に View / ViewModel を追加
- 新しい Service は `Core/Services/` にプロトコルを定義し、`AppContainer` に追加
- Post-MVP の Widget 追加時は、SwiftData の `ModelConfiguration` を App Group 共有に変更し、Widget ターゲットを追加

---

## テスト戦略

### ユニットテスト (XCTest)

| 対象 | 重点 | カバレッジ目標 |
|------|------|--------------|
| `Core/Domain/`（`StreakCalculator` 等） | 境界条件・想定外入力 | **90%以上** |
| `Core/Services/`（`RecordService`, `HabitService` 等） | ビジネスルール | **80%以上** |
| `Core/Repositories/` | SwiftData の in-memory Container でのCRUD | **70%以上** |
| `ViewModels` | 状態遷移、エラーハンドリング | **60%以上** |
| `View` | スナップショットで補完（必須としない） | - |

### スナップショットテスト（任意）

- 主要な SwiftUI コンポーネント（`HabitRow`, `WeeklyHeatmapView`, `PaywallView`）
- ライブラリは Post-MVP で導入を検討（MVP では手動 Preview 確認）

### UI テスト (XCTest UI Testing)

- 起動 → オンボーディング完了 → 習慣登録 → Done → レポート確認のハッピーパス
- 6件目の習慣登録試行 → ペイウォール表示
- StoreKit Configuration File でサンドボックス購入をテスト

### 手動検証

- TestFlight 配信での社内 / クローズドβ検証
- アクセシビリティ検証（VoiceOver 有効・Dynamic Type 最大）
- 古いデバイスでのパフォーマンス確認（iPhone 13 / iOS 17）

---

## ビルド・配信

| 項目 | 内容 |
|------|------|
| バンドル ID | `com.[organization].dailyactions`（実際の値は確定後に Xcode で設定） |
| ビルド構成 | `Debug`（開発）/ `Release`（本番） |
| Scheme | `Daily Actions`（既定）。Test / TestFlight 用のサブ Scheme は MVP では作成しない |
| 署名 | Automatic Signing（個人アカウントの場合）/ 法人化時に Manual に切替 |
| 配信フロー | 開発 → TestFlight（社内＋外部テスター） → App Store |
| バージョニング | `MARKETING_VERSION`（例: `1.0.0`） + `CURRENT_PROJECT_VERSION`（ビルドごとに +1） |
| App Group ID（Post-MVP） | `group.com.[organization].dailyactions` |

### App Store 提出物

- スクリーンショット: iPhone 6.9"（必須）/ 6.5"（必須）/ 5.5"（必要に応じて）
- プレビュー動画（任意）
- App Privacy（Nutrition Label）
- 利用規約・プライバシーポリシー URL（GitHub Pages 等で公開）

---

## CI / CD

### MVP 段階の方針

- ローカル開発のみを基本とし、**MVP 段階では CI を導入しない**
  - 理由: 個人開発の規模で macOS ランナーの維持コストが見合わない
  - 代替: Pre-commit / Pre-push フックで Lint と Format を実行

### Post-MVP（チーム化または β 開始時）

- **Xcode Cloud** を第一候補に検討（Apple 公式・設定が最小）
- ジョブ:
  - `xcodebuild build`（Debug / Release）
  - `xcodebuild test`（ユニット + UI）
  - `swiftlint lint --strict`
  - `swift-format lint -r src/`
  - TestFlight への自動配信

---

## 技術的制約

| 制約 | 内容 |
|------|------|
| Xcode の最低バージョン | 15.4（Swift 5.10、iOS 17 SDK） |
| iOS の最低デプロイメントターゲット | 17.0 |
| AdMob SDK の制約 | iOS 13+（本アプリの最低 17 を満たすため OK） |
| StoreKit 2 の要件 | iOS 15+（同上） |
| SwiftData の制約 | iOS 17+ 専用、CloudKit 連携は要 App Group |

---

## 依存関係管理

### Swift Package Manager の管理方針

- **安定版**は `from: "x.y.0"` で minor 以下の自動更新を許容
- **破壊的変更のリスクが高い依存**は `exact: "x.y.z"` で固定
- 新規依存追加時は PR レビューで「本当に必要か」「内製で代替できないか」を必ず議論

### 依存ライブラリ一覧

| ライブラリ | バージョン指定 | 用途 |
|-----------|--------------|------|
| `googleads/swift-package-manager-google-mobile-ads` | `from: "11.0.0"` | AdMob バナー広告 |
| `apple/swift-collections` | `from: "1.1.0"` | `OrderedDictionary` 等 |

> 上記以外はシステムフレームワーク（StoreKit 2、Core Haptics、AVFoundation、UserNotifications、Swift Charts、SwiftData、WidgetKit）で完結する。

### Info.plist と Capabilities

| 項目 | 設定 | タイミング |
|------|------|----------|
| Background Modes | （MVP では不要） | Post-MVP のウィジェット導入時に追加検討 |
| App Groups | `group.com.[organization].dailyactions` | Post-MVP（Widget 連携時） |
| Push Notifications | （MVP では不要、ローカル通知のみ） | リモート通知導入時に追加 |
| In-App Purchase | 有効化必須 | StoreKit 2 利用のため必須 |
| iCloud（CloudKit） | （MVP では不要） | F-11 導入時 |
