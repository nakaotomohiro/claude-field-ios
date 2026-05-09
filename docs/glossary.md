# プロジェクト用語集 (Glossary)

## 概要

本ドキュメントは Daily Actions プロジェクトで使用される用語を統一的に定義する。
PRD・機能設計書・アーキテクチャ設計書・リポジトリ構造定義書・開発ガイドラインで使用される用語の正本として運用する。

**更新日**: 2026-05-07

---

## 目次

- [ドメイン用語](#ドメイン用語)
- [ステータス・状態](#ステータス状態)
- [アーキテクチャ用語](#アーキテクチャ用語)
- [技術用語](#技術用語)
- [略語・頭字語](#略語頭字語)
- [iOS / Apple プラットフォーム用語](#ios--apple-プラットフォーム用語)
- [データモデル用語](#データモデル用語)
- [エラー・例外](#エラー例外)
- [計算・アルゴリズム](#計算アルゴリズム)
- [プロジェクト運用用語](#プロジェクト運用用語)
- [索引](#索引)

---

## ドメイン用語

### 習慣 (Habit)

**定義**: ユーザーが継続したい行動の単位。アプリの中心的な登録対象。

**説明**: 習慣名・ジャンル・所要時間（任意）・週目標回数を持つ。並び替え・アーカイブ・削除が可能。
1ユーザーあたりの登録数は無料版で5個まで、Premium で無制限。

**関連用語**: [ジャンル](#ジャンル-habitgenre)、[週目標回数](#週目標回数-weeklytargetcount)、[日次記録](#日次記録-dailyrecord)、[アーカイブ](#アーカイブ-archive)

**Swift 型**: `Habit`（[`src/Daily Actions/Daily Actions/Core/Models/Habit.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Models/Habit.swift)）

**英語表記**: Habit

---

### 日次記録 (Daily Record)

**定義**: 1日 × 1 習慣 のステータスを表すレコード。

**説明**: ステータスは「Done（実施済み）」「Skip（スキップ）」のいずれか。
「Undone（未実施）」は**レコードを持たない**ことで表現する（書き込みコスト削減のため）。
日付は当該日の 00:00（ユーザーローカル時刻）に正規化される。

**関連用語**: [記録ステータス](#記録ステータス-recordstatus)、[日付正規化](#日付正規化-date-normalization)

**Swift 型**: `DailyRecord`（[`src/Daily Actions/Daily Actions/Core/Models/DailyRecord.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Models/DailyRecord.swift)）

**英語表記**: Daily Record

---

### ジャンル (HabitGenre)

**定義**: 習慣を分類するためのプリセットカテゴリ。アイコンとカラーが紐づく。

**値の定義**:

| 値 | 表示名 | アイコン (SF Symbols) |
|---|--------|----------------------|
| `health` | 健康 | `heart.fill` |
| `study` | 学習 | `book.fill` |
| `work` | 仕事 | `briefcase.fill` |
| `hobby` | 趣味 | `guitars.fill` |
| `lifestyle` | 生活 | `house.fill` |
| `other` | その他 | `circle.fill` |

**説明**: ジャンルごとに固有のカラーを持ち、UI 上でカードや進捗のアクセントカラーとして使われる。
カラーは Asset Catalog で `Genre[Genre名].colorset` として定義（Light/Dark 両対応）。
カスタムジャンル追加は MVP では非対応（Post-MVP 検討）。

**Swift 型**: `HabitGenre`（[`src/Daily Actions/Daily Actions/Core/Models/HabitGenre.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Models/HabitGenre.swift)）

**英語表記**: Habit Genre

---

### 週目標回数 (Weekly Target Count)

**定義**: 1週間あたり、その習慣を Done にしたい回数。1〜7 の整数。

**説明**: 習慣登録時に設定する。レポートで進捗バーや「あと N 回でこの習慣の今週目標達成」表示の根拠となる。
[週達成演出](#週達成演出-weeklyachieved-feedback)の発火条件にもなる。

**関連用語**: [週起点](#週起点-week-start-day)、[週達成演出](#週達成演出-weeklyachieved-feedback)

**英語表記**: Weekly Target Count

---

### 週起点 (Week Start Day)

**定義**: 週の最初の曜日。1週間の境界を決める設定値。

**値の定義**:
- `sunday`（日曜開始）— **デフォルト**
- `monday`（月曜開始）

**説明**: 設定画面でユーザーが切替可能。週間レポートの集計範囲・週目標達成判定の境界はこの値に従う。

**Swift 型**: `WeekStartDay`

**英語表記**: Week Start Day

---

### 連続 (Streak)

**定義**: ある習慣について、当該日から過去に向けて連続して Done が記録されている日数。

**説明**:
- `Skip` は連続を**中断しない**（連続は維持されるが、加算もしない）
- `Undone`（レコード未作成）が出現した時点で連続終了
- 算出ロジックは [StreakCalculator](#streakcalculator) を参照

**関連用語**: [演出レベル](#演出レベル-feedbacklevel)、[StreakCalculator](#streakcalculator)、[記録ステータス](#記録ステータス-recordstatus)

**英語表記**: Streak

---

### 演出レベル (FeedbackLevel)

**定義**: Done を記録した瞬間に再生する演出（音 + ハプティック + アニメーション）の段階。

**値の定義**:

| 値 | 発火条件 | 演出 |
|---|---------|------|
| `none` | 巻き戻し操作（Done → Undone） | 演出なし |
| `base` | 通常の Done | 軽いタップ音 + ハプティック軽め |
| `streak2` | 前日も Done（連続2日成立） | 少し華やかな音 + ハプティック中 |
| `streak5OrMore` | 5日以上連続継続 | より華やかな音 + 視覚エフェクト |
| `weeklyAchieved` | 当週の目標回数を初めて達成 | 最も豪華な音 + 紙吹雪等 |

**説明**: 判定ロジックは [FeedbackLevelDeterminer](#feedbackleveldeterminer) を参照。
優先度は `weeklyAchieved` > `streak5OrMore` > `streak2` > `base` の順。

**関連用語**: [連続](#連続-streak)、[FeedbackLevelDeterminer](#feedbackleveldeterminer)、[FeedbackService](#feedbackservice)

**英語表記**: Feedback Level

---

### 週達成演出 (Weekly Achieved Feedback)

**定義**: 当週の目標回数を初めて達成した瞬間に再生される最も華やかな演出。

**説明**: `FeedbackLevel.weeklyAchieved` が発火するタイミング。週内で1回のみ再生される。
判定は「今回の Done 操作で初めて、当週の Done 件数 = `weeklyTargetCount` になったか」をチェックする。

**関連用語**: [演出レベル](#演出レベル-feedbacklevel)、[週目標回数](#週目標回数-weekly-target-count)

---

### アーカイブ (Archive)

**定義**: 習慣を一時停止状態にする操作。レポートには集計対象として残るが、「今日」タブには表示されない。

**説明**: 完全削除との違い:
- **アーカイブ**: 過去データ保持・レポート集計対象。再有効化可能
- **削除**: 論理削除。レポート集計からも除外

**関連用語**: [習慣](#習慣-habit)

**英語表記**: Archive

---

### ペイウォール (Paywall)

**定義**: 無料ユーザーが Premium 限定機能に到達した際に表示する課金訴求画面。

**説明**: プラン比較表・購入ボタン・購入復元リンクを含む。
出現トリガー: 6個目の習慣登録試行、過去履歴閲覧試行、設定からの「アップグレード」など。

**関連用語**: [Premium プラン](#premium-プラン)、[Free プラン](#free-プラン)

**Swift 型**: `PaywallView` / `PaywallViewModel`

**英語表記**: Paywall

---

### Free プラン

**定義**: 無料で利用できるデフォルトのプラン。広告表示あり。

**主な制限**:
- 登録できる習慣数: **5個まで**
- レポート参照範囲: 直近1週間のみ
- ウィジェット: 不可
- テーマ・カラー変更: 不可
- データのエクスポート / バックアップ: 不可
- iCloud 同期: 不可

**関連用語**: [Premium プラン](#premium-プラン)、[ペイウォール](#ペイウォール-paywall)

**英語表記**: Free

---

### Premium プラン

**定義**: 課金により全機能を解放する有料プラン。広告非表示。

**価格**:
- 月額: **500 円 / 月**
- 年額: **4,800 円 / 年**（月額換算で約 20% お得）

**説明**: StoreKit 2 ベースの自動更新サブスクリプション。Apple 規約に従い、購入復元（Restore）に対応する。

**関連用語**: [Free プラン](#free-プラン)、[ペイウォール](#ペイウォール-paywall)、[StoreKit 2](#storekit-2)

**英語表記**: Premium

---

### シェア機能 (Report Share)

**定義**: 週間／全体レポートを画像化して、iOS 標準の Share Sheet 経由で SNS や保存先に送る機能。

**説明**: アプリ名・期間・主要数値・ジャンルカラーを含むレポート画像を `ImageRenderer` で生成。
個人特定可能な情報（メールアドレス・購入情報）は含めない。
オーガニック流入を狙う差別化機能であり、MVP に含む。

**関連用語**: [ShareService](#shareservice)、[レポート](#レポート-report)

**英語表記**: Share

---

### レポート (Report)

**定義**: 習慣の達成状況を可視化する機能。週間レポートと全体レポートの2種で構成。

**週間レポート**:
- 当週の達成率（全体／習慣別）
- 7日間ヒートマップ
- 先週との比較
- 「あと N 回」表示

**全体レポート**:
- 累積 Done 数
- ジャンル別の傾向
- 最長連続記録（streak）
- 全体達成率

**説明**: 月間 / 年間レポートは MVP・Post-MVP ともに追加予定なし（週間 + 全体に絞る方針）。

**関連用語**: [シェア機能](#シェア機能-report-share)、[ReportService](#reportservice)、[WeeklyProgressCalculator](#weeklyprogresscalculator)

---

## ステータス・状態

### 記録ステータス (RecordStatus)

**定義**: ある習慣の特定日における実施状況を表す列挙型。

**Swift 型**:
```swift
enum RecordStatus: String, Codable, CaseIterable {
    case done
    case skip
    case undone   // 永続化されない論理状態
}
```

**取りうる値と遷移**:

| ステータス | 意味 | 永続化 | UI 表現 |
|----------|------|--------|---------|
| `undone` | 未実施（初期状態） | レコード非存在 | 薄いグレーの円 |
| `done` | 実施済み | レコード存在 | ジャンルカラーで塗りつぶし＋チェック |
| `skip` | 今日はスキップ | レコード存在 | グレーで斜線 |

**状態遷移図**:

```mermaid
stateDiagram-v2
    [*] --> undone: 日付境界（00:00）
    undone --> done: タップ
    done --> undone: 再タップ（取り消し）
    undone --> skip: 長押し → Skip 選択
    done --> skip: 長押し → Skip 選択
    skip --> undone: 長押し → Skip 解除
    skip --> done: 長押し → Done
```

**Swift 表現**: [`Core/Models/RecordStatus.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Models/RecordStatus.swift)

---

## アーキテクチャ用語

### MVVM

**正式名称**: Model-View-ViewModel

**意味**: View の状態管理を ViewModel が担う UI アーキテクチャパターン。

**本プロジェクトでの適用**:
- `View`（SwiftUI）: 表示とユーザー入力の受付のみ
- `ViewModel`（`@Observable`、`@MainActor`）: 状態保持・[Service](#service--usecase) 呼び出し
- `Service` / `Repository` をさらに分離して責務を細分化

**関連用語**: [Service / UseCase](#service--usecase)、[Repository](#repository)、[@Observable](#observable)

---

### Repository

**定義**: データソース（SwiftData / UserDefaults / Keychain）への入出力を抽象化するレイヤー。

**本プロジェクトでの適用**:
- プロトコルと具象実装をペアで定義（`HabitRepositoryProtocol` + `HabitRepository`）
- ビジネスロジック禁止
- [Service](#service--usecase) からプロトコル経由で利用される

**実装箇所**: `src/Daily Actions/Daily Actions/Core/Repositories/`

**関連用語**: [Service / UseCase](#service--usecase)、[SwiftData](#swiftdata)、[依存性注入 (DI)](#依存性注入-di)

---

### Service / UseCase

**定義**: ビジネスロジックを実装し、複数の Repository や外部 SDK を調整するレイヤー。

**本プロジェクトでの主要 Service**:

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

**実装箇所**: `src/Daily Actions/Daily Actions/Core/Services/`

**関連用語**: [Repository](#repository)、[依存性注入 (DI)](#依存性注入-di)

---

### ViewModel

**定義**: View の状態を保持し、Service プロトコルを呼び出してその結果を View に提示するレイヤー。

**本プロジェクトでの規約**:
- `@MainActor` を必須付与
- `@Observable` マクロを採用（`ObservableObject` は使わない）
- `import SwiftUI` 禁止（純粋なロジック層に保つ）

**例**:
```swift
@MainActor
@Observable
final class TodayViewModel {
    private(set) var habitsWithStatus: [HabitWithTodayStatus] = []
    private let habitService: HabitServiceProtocol
    init(habitService: HabitServiceProtocol) { ... }
}
```

**関連用語**: [@Observable](#observable)、[Service / UseCase](#service--usecase)

---

### AppContainer

**定義**: アプリ全体の依存性注入（DI）コンテナ。すべての Service / Repository の具象を保持する。

**本プロジェクトでの適用**:
- アプリ起動時に `AppContainer.makeProduction(modelContainer:)` で構築
- `@Environment(\.container)` で全 View に提供
- テスト時は `AppContainer.makeTest()`、Preview 時は `AppContainer.makePreview()` に差し替え

**実装箇所**: `src/Daily Actions/Daily Actions/App/AppContainer.swift`

**関連用語**: [依存性注入 (DI)](#依存性注入-di)

---

### 依存性注入 (DI)

**正式名称**: Dependency Injection

**意味**: オブジェクトが必要とする依存関係を、自身で生成するのではなく外部から注入される設計パターン。

**本プロジェクトでの適用**:
- 各 Service / Repository はプロトコルとして定義
- 具象は ViewModel のイニシャライザから注入
- `AppContainer` が組み立てを担う

**メリット**:
- テスト時にモック実装に差し替え可能
- レイヤー間の結合度を下げる

---

### レイヤードアーキテクチャ

**定義**: システムを役割ごとに複数の層に分割し、上位層から下位層への一方向依存を持たせる設計パターン。

**本プロジェクトでの適用**:

```
View → ViewModel → Service → Repository → Data Source
```

**禁止される依存**:
- `Core/Domain` / `Core/Models` → SwiftUI / UIKit
- `Core/Repositories` → `Core/Services`
- `Features/[A]` → `Features/[B]`（横断は Service 経由）

**実装**: ディレクトリ構造に反映（[`repository-structure.md`](./repository-structure.md) 参照）

---

## 技術用語

### Swift

**定義**: Apple が提供する iOS / macOS 等のプログラミング言語。

**バージョン**: 5.10+

**選定理由**: Apple 公式言語、最新 iOS API への即応、SwiftLint / swift-format の充実、`async/await` / Macro / Observation 等の現代的機能。

**公式サイト**: <https://www.swift.org/>

---

### SwiftUI

**定義**: Apple が提供する宣言的 UI フレームワーク。

**バージョン**: iOS 17+

**本プロジェクトでの用途**: 全画面・全コンポーネントを SwiftUI で実装。AdMob バナーのみ `UIViewRepresentable` で UIKit を橋渡しする。

**選定理由**:
- `@Observable` による細粒度な再描画
- `NavigationStack`, `TabView`, `Charts` などの最新コンポーネント
- Preview による高速反復

**公式サイト**: <https://developer.apple.com/xcode/swiftui/>

---

### SwiftData

**定義**: SwiftUI と統合された Apple 公式の永続化フレームワーク。

**バージョン**: iOS 17+

**本プロジェクトでの用途**: `Habit` / `DailyRecord` の永続化。`@Model` + `@Query` で SwiftUI と統合。
将来的な CloudKit 同期（iCloud 同期）にも対応可能。

**関連用語**: [@Model](#model)、[ModelContainer](#modelcontainer)

**公式ドキュメント**: <https://developer.apple.com/documentation/swiftdata>

---

### Observation / @Observable

**定義**: iOS 17 で導入された、状態オブジェクトを宣言する Swift Macro 機構。`ObservableObject` の後継。

**バージョン**: iOS 17+

**本プロジェクトでの用途**: 全 ViewModel で `@Observable` を採用。`@Bindable` で View にバインドする。
`ObservableObject` / `@Published` は使わない。

**メリット**:
- 再描画の粒度が細かい（プロパティ単位）
- ボイラープレートが少ない

---

### StoreKit 2

**定義**: Apple が提供する iOS の課金フレームワーク（第2世代、async/await 対応）。

**バージョン**: iOS 15+

**本プロジェクトでの用途**: 月額・年額の自動更新サブスクリプション、購入復元、レシート検証。

**主要 API**:
- `Product.products(for:)`: 商品取得
- `Product.purchase()`: 購入
- `Transaction.currentEntitlements`: 現在の有効購入
- `Transaction.verified` / `Transaction.unverified`: トランザクション検証

**関連用語**: [Premium プラン](#premium-プラン)、[Sandbox / StoreKit Configuration](#sandbox--storekit-configuration-file)

---

### Google Mobile Ads SDK (AdMob)

**定義**: Google が提供する iOS 向け広告配信 SDK。

**バージョン方針**: `from: "11.0.0"`（SPM）

**本プロジェクトでの用途**: 無料ユーザー向けにバナー広告を3画面（ホーム・レポート・設定）で表示。
インタースティシャル / リワード広告は MVP では使用しない。

**関連用語**: [ATT (App Tracking Transparency)](#att-app-tracking-transparency)、[IDFA](#idfa)

**公式ドキュメント**: <https://developers.google.com/admob/ios/quick-start>

---

### Core Haptics

**定義**: iOS のハプティック（触覚フィードバック）を細かく制御する Apple 公式フレームワーク。

**本プロジェクトでの用途**: Done 記録時の触覚フィードバック。演出レベルに応じて強度を変える。
マナーモード時もハプティックは継続再生する。

**関連用語**: [演出レベル](#演出レベル-feedbacklevel)、[FeedbackService](#feedbackservice)

---

### AVFoundation

**定義**: Apple のオーディオ／メディア処理フレームワーク。

**本プロジェクトでの用途**: `AVAudioPlayer` で効果音（`.caf` 形式、4種類）を低レイテンシで再生。
Service 起動時に `prepareToPlay()` でプリロードし初回再生のレイテンシを抑える。

---

### Swift Charts

**定義**: SwiftUI に統合された Apple 公式のチャート描画 API。

**バージョン**: iOS 16+

**本プロジェクトでの用途**: レポート画面のグラフ描画（折れ線、棒、ヒートマップ）。

---

### WidgetKit

**定義**: ホーム画面・ロック画面ウィジェットを実装するための Apple 公式フレームワーク。

**バージョン**: iOS 14+ / インタラクティブ機能は iOS 17+

**本プロジェクトでの用途**: Post-MVP（F-10）でホーム画面・ロック画面に「今日の習慣」一覧と Done トグルを実装予定。
インタラクティブ機能には [AppIntent](#appintent) を併用する。

---

### Swift Package Manager (SPM)

**定義**: Apple 公式のパッケージ管理システム。

**本プロジェクトでの用途**: 依存ライブラリ（Google Mobile Ads SDK、swift-collections）の管理。

**バージョン管理方針**:
- 安定版: `from: "x.y.0"`（minor まで自動更新）
- 破壊的変更リスク高: `exact: "x.y.z"` で固定

---

### SwiftLint

**定義**: Swift コードの静的解析ツール。

**バージョン方針**: 0.55+

**設定ファイル**: `.swiftlint.yml`（リポジトリルート）

**本プロジェクトでの用途**: コーディング規約の自動チェック。pre-commit / Post-MVP の CI で実行。

---

### swift-format

**定義**: Apple 公式の Swift コードフォーマッタ。

**バージョン方針**: 510.1+

**設定ファイル**: `.swift-format`（リポジトリルート）

**本プロジェクトでの用途**: フォーマット自動整形と CI チェック。

---

### XCTest

**定義**: Apple 公式のテストフレームワーク。

**本プロジェクトでの用途**:
- ユニットテスト（`Daily ActionsTests`）
- UI テスト（`Daily ActionsUITests`、XCTest UI Testing）

**関連用語**: [TDD](#tdd)、[Given-When-Then](#given-when-then)

---

### @Model

**定義**: SwiftData が提供する、永続化対象クラスを宣言するための Swift Macro。

**例**:
```swift
@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    // ...
}
```

**関連用語**: [SwiftData](#swiftdata)、[ModelContainer](#modelcontainer)

---

### ModelContainer

**定義**: SwiftData における、永続化ストアと `@Model` クラスを束ねるコンテナ。

**本プロジェクトでの利用**:
- 本番: `ModelConfiguration(isStoredInMemoryOnly: false, cloudKitDatabase: .none)`
- テスト: `isStoredInMemoryOnly: true` の in-memory コンテナ
- Post-MVP（iCloud 同期）: `cloudKitDatabase: .private(...)` に切替

**実装ヘルパー**: `Daily ActionsTests/Helpers/ModelContainerFactory.swift`

---

## 略語・頭字語

### MVP

**正式名称**: Minimum Viable Product

**意味**: 必要最小限の機能を備えた最初のリリース。

**本プロジェクトでの定義**: PRD の優先度 P0（必須）に位置付けられた機能群（F-01〜F-09）。
ウィジェット・iCloud 同期・テーマ変更等は Post-MVP（P1/P2）。

---

### MVVM

**正式名称**: Model-View-ViewModel

→ [アーキテクチャ用語の MVVM](#mvvm) を参照

---

### KPI

**正式名称**: Key Performance Indicator

**意味**: プロダクトの成功を測る重要な定量指標。

**本プロジェクトの主要 KPI**: ダウンロード数、MAU、7日／30日継続率、有料転換率、クラッシュフリー率、App Store 評価。

詳細は [`product-requirements.md`](./product-requirements.md) の「成功指標」セクション参照。

---

### MAU / DAU

**正式名称**: Monthly Active Users / Daily Active Users

**意味**: 月次アクティブユーザー数 / 日次アクティブユーザー数。

**本プロジェクトでの目標**: MAU 5,000（リリース後6ヶ月）。

---

### ATT (App Tracking Transparency)

**正式名称**: App Tracking Transparency

**意味**: iOS 14.5+ で必須化された、ユーザートラッキング許可を求めるフレームワーク。

**本プロジェクトでの扱い**:
- 初回起動時に `NSUserTrackingUsageDescription` 文言とともに許可リクエスト
- 拒否時は AdMob を非パーソナライズ広告でリクエスト
- 表示済みフラグを `UserSettings.hasShownATTPrompt` で保持

**Info.plist キー**: `NSUserTrackingUsageDescription`

---

### IDFA

**正式名称**: Identifier for Advertisers

**意味**: 広告配信のためにユーザーを識別する識別子。ATT 許可時のみ取得可能。

**本プロジェクトでの扱い**: ATT 許可時のみ AdMob に渡し、パーソナライズ広告を配信する。

---

### ATS (App Transport Security)

**正式名称**: App Transport Security

**意味**: HTTPS 通信を強制する iOS のセキュリティ機構。

**本プロジェクトでの方針**: **例外なし**（`NSAllowsArbitraryLoads` を Info.plist に追加しない）。

---

### App Group

**定義**: 同一開発者の複数のアプリ・拡張間でデータを共有する仕組み。

**本プロジェクトでの扱い**: MVP では未使用。Post-MVP（F-10：ウィジェット）で `group.com.[organization].dailyactions` を導入予定。

---

### CRUD

**正式名称**: Create / Read / Update / Delete

**意味**: データ操作の基本4種。

**本プロジェクトでの利用**: Repository プロトコルが提供する操作の総称。

---

### CI / CD

**正式名称**: Continuous Integration / Continuous Delivery

**意味**: コード変更を自動的にビルド・テスト・配信する仕組み。

**本プロジェクトでの方針**: MVP 段階では導入せず、Git フックでローカル品質チェックのみ実施。
Post-MVP で **Xcode Cloud** を採用候補とする。

---

### TDD

**正式名称**: Test-Driven Development

**意味**: テストを先に書いてから実装を行う開発手法。

**本プロジェクトでの方針**: ロジック層（Domain / Service / Repository）で TDD を採用推奨。ViewModel は適宜。

**関連用語**: [Given-When-Then](#given-when-then)、[XCTest](#xctest)

---

## iOS / Apple プラットフォーム用語

### TestFlight

**定義**: Apple が提供する iOS アプリのベータ配信プラットフォーム。

**本プロジェクトでの扱い**: 社内検証 + クローズドβテスト時に利用。App Store 審査前の動作確認手段。

---

### App Privacy / Nutrition Label

**定義**: App Store Connect でアプリが収集するデータ種別を開示する仕組み。

**本プロジェクトでの開示内容**:
- 利用状況データ（記録イベント等）: アプリと連携しない
- 診断データ（クラッシュ）: アプリと連携しない
- 識別子（IDFA）: アプリと連携する（ATT 許可時のみ）

---

### Dynamic Type

**定義**: ユーザーの設定したシステムフォントサイズに追従する iOS 機能。

**本プロジェクトでの方針**: 最大 XXL までレイアウト崩れがないことを保証する。

---

### VoiceOver

**定義**: 視覚障害者向けの iOS スクリーンリーダー機能。

**本プロジェクトでの方針**: すべてのインタラクティブ要素に `accessibilityLabel`（必要に応じて `accessibilityHint`）を付与。
カードのトグル操作には `accessibilityValue` で「未達成／達成済／スキップ」を読み上げる。

---

### Universal App

**定義**: iPhone / iPad の双方で動作する単一バイナリのアプリ。

**本プロジェクトでの方針**: MVP から Universal で出荷。iPad は SwiftUI の標準レイアウトで動作する範囲のみ保証し、専用最適化（Split View 等）は Post-MVP（F-15）。

---

### Sandbox / StoreKit Configuration File

**定義**: 課金フローを本番購入なしでテストするための仕組み。

**本プロジェクトでの利用**:
- Xcode に StoreKit Configuration File を追加し、月額・年額プランを定義
- UI テスト Scheme で構成ファイルを指定し、購入フローを検証

---

### AppIntent

**定義**: ユーザー操作（Siri / ショートカット / インタラクティブウィジェット）からアプリ機能を呼び出すための iOS 16+ フレームワーク。

**本プロジェクトでの利用**: Post-MVP（F-10）でウィジェットからの Done トグルを実装する際に使用。

---

### Keychain

**定義**: iOS の機密情報を暗号化して保存する OS 標準のセキュアストレージ。

**本プロジェクトでの利用**: StoreKit 2 のレシート、課金状態の永続保管。

---

### UserDefaults

**定義**: 軽量な KV 形式の設定値を保存する iOS 標準のストレージ。

**本プロジェクトでの利用**: `UserSettings`（週起点・効果音設定・通知設定など）、課金状態の高速読みキャッシュ。

---

## データモデル用語

### UserSettings

**定義**: アプリのユーザー設定値をまとめた構造体。

**Swift 型**: `UserSettings`

**主要フィールド**:
- `weekStartDay: WeekStartDay`（既定 `.sunday`）
- `isSoundEnabled: Bool`
- `isHapticEnabled: Bool`
- `isDailyReminderEnabled: Bool`
- `dailyReminderTime: DateComponents`（既定 21:00）
- `hasCompletedOnboarding: Bool`
- `hasShownATTPrompt: Bool`

**永続化先**: UserDefaults（JSON エンコード）

---

### EntitlementStatus

**定義**: ユーザーの課金状態を表す構造体。

**Swift 型**: `EntitlementStatus`

**主要フィールド**:
- `plan: Plan`（`.free` / `.premiumMonthly` / `.premiumYearly`）
- `isActive: Bool`
- `expirationDate: Date?`
- `lastVerifiedAt: Date`

**永続化先**: Keychain（プライマリ）+ UserDefaults（読み込み高速化キャッシュ）

**関連用語**: [Premium プラン](#premium-プラン)、[StoreKit 2](#storekit-2)

---

## エラー・例外

### AppError

**型名**: `AppError`

**準拠**: `LocalizedError`

**実装箇所**: [`Core/Errors/AppError.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Errors/AppError.swift)

**ケース**:

| ケース | 発生条件 | UI 対応 |
|--------|---------|--------|
| `validation(field:message:)` | 入力検証エラー | フィールドにエラーメッセージ表示 |
| `freeLimitExceeded(limit:)` | 無料版で習慣登録上限到達 | ペイウォール表示 |
| `storage(underlying:)` | SwiftData 等の永続化失敗 | アラート + リトライ |
| `purchase(underlying:)` | StoreKit 2 の購入失敗 | アラート + 復元誘導 |
| `purchaseCancelled` | ユーザーが購入をキャンセル | サイレント（ログのみ） |
| `adLoadFailed` | 広告読み込み失敗 | バナー領域を縮小、UI 表示なし |
| `unknown(Error)` | 想定外エラー | 汎用アラート + クラッシュレポート |

**例**:
```swift
guard !data.name.isEmpty else {
    throw AppError.validation(field: "name", message: "習慣名は必須です")
}

if currentHabits.count >= 5 && !entitlement.isPremium {
    throw AppError.freeLimitExceeded(limit: 5)
}
```

---

## 計算・アルゴリズム

### StreakCalculator

**定義**: 連続日数（streak）を算出する純粋関数群。

**実装箇所**: [`Core/Domain/StreakCalculator.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Domain/StreakCalculator.swift)

**アルゴリズム**:
1. 当日から過去に向けてカーソルを進める
2. レコードが存在しない（Undone）日が出たら終了
3. `Done` の日: streak を加算 + カーソルを1日戻す
4. `Skip` の日: streak は加算せず、カーソルを1日戻す（連続は維持）

**入力**: `[DailyRecord]`、`today: Date`、`Calendar`
**出力**: `Int`（連続日数）

**関連用語**: [連続](#連続-streak)、[記録ステータス](#記録ステータス-recordstatus)

---

### FeedbackLevelDeterminer

**定義**: Done を記録した瞬間に再生する [演出レベル](#演出レベル-feedbacklevel) を判定する純粋関数。

**実装箇所**: [`Core/Domain/FeedbackLevelDeterminer.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Domain/FeedbackLevelDeterminer.swift)

**判定優先順位**（最初に該当したものを返す）:
1. `weeklyAchieved`: 当週の Done 件数が今回の操作で初めて `weeklyTargetCount` に到達
2. `streak5OrMore`: 当日含む連続 Done 日数 ≥ 5
3. `streak2`: 前日も Done（連続日数 ≥ 2 かつ < 5）
4. `base`: 上記いずれにも該当しない通常 Done

**特殊ケース**: 巻き戻し（Done → Undone）の場合は `none` を返し演出を再生しない。

---

### WeeklyProgressCalculator

**定義**: 当週の達成率と進捗を集計する純粋関数。

**実装箇所**: [`Core/Domain/WeeklyProgressCalculator.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Domain/WeeklyProgressCalculator.swift)

**主要計算**:
- 習慣別進捗 = `当週Done件数 / weeklyTargetCount × 100`（100% 上限）
- 全体達成率 = 各習慣の進捗（0..1 クリップ）の平均 × 100
- 残り回数 = `max(weeklyTargetCount - 当週Done件数, 0)`

**関連用語**: [週起点](#週起点-week-start-day)、[週目標回数](#週目標回数-weekly-target-count)

---

### 日付正規化 (Date Normalization)

**定義**: 「その日」を一意に表現するため、`Date` を当日 00:00（ユーザーローカルタイム）に丸める処理。

**実装箇所**: [`Core/Domain/DateNormalizer.swift`](../src/Daily%20Actions/Daily%20Actions/Core/Domain/DateNormalizer.swift) / `Calendar.current.startOfDay(for:)`

**目的**: タイムゾーン跨ぎ・夏時間境界でも一意な「その日」を表現する。記録の保存・検索の双方で同じルールで正規化する。

**MVP の方針**: 端末の現在のタイムゾーンを正とする（タイムゾーン移動による複製レコードは許容）。

---

### Given-When-Then

**定義**: テストコードの記述パターン。前提条件・操作・期待結果を明示的に分ける。

**例**:
```swift
func test_currentStreak_skipDoesNotResetStreak_returnsCorrectCount() {
    // Given：前提条件のセットアップ
    let calculator = StreakCalculator()
    let records: [DailyRecord] = [...]

    // When：テスト対象の操作
    let streak = calculator.currentStreak(records: records, today: today, calendar: cal)

    // Then：期待結果の検証
    XCTAssertEqual(streak, 2)
}
```

---

## プロジェクト運用用語

### 永続ドキュメント (Persistent Document)

**定義**: `docs/` 配下に長期保存される、プロジェクトの基本設計を記述したドキュメント群。

**対象**:
- `product-requirements.md`（PRD）
- `functional-design.md`（機能設計書）
- `architecture.md`（技術仕様書）
- `repository-structure.md`（リポジトリ構造定義書）
- `development-guidelines.md`（開発ガイドライン）
- `glossary.md`（本ドキュメント）

**特徴**:
- 頻繁に更新されない
- プロジェクト全体の「北極星」
- 設計判断の根拠を保持

**関連用語**: [ステアリングファイル](#ステアリングファイル-steering-file)、[アイデアドキュメント](#アイデアドキュメント-idea-document)

---

### ステアリングファイル (Steering File)

**定義**: 短期的なタスク管理のために `.steering/[YYYYMMDD]-[task-name]/` 配下に作成される一時ドキュメント群。

**構成**:
- `requirements.md`: 今回の作業の要求内容
- `design.md`: 変更内容の設計
- `tasklist.md`: 具体的なタスクリスト

**ライフサイクル**: 作業ごとに作成され、完了後はアーカイブまたは削除される。`.gitignore` でローカル運用とする。

**例**: `.steering/20260520-add-streak-celebration/`

---

### アイデアドキュメント (Idea Document)

**定義**: `docs/ideas/` 配下に保存される、壁打ち・ブレインストーミングの成果物。

**特徴**: 自由形式（構造化は最小限）。`/setup-project` 実行時に自動的に読み込まれ、PRD 作成の材料となる。

**例**: `docs/ideas/habit-tracker-concept.md`

---

### Post-MVP

**定義**: MVP リリース後に追加する機能群。優先度 P1（重要）と P2（できれば）に分類される。

**主な対象**: ウィジェット（F-10）、iCloud 同期 / バックアップ（F-11）、テーマ変更（F-12）、Apple Watch（F-13）、Siri 連携（F-14）、iPad 専用 UI（F-15）、英語ローカライゼーション（F-16）。

---

### Conventional Commits

**定義**: コミットメッセージのフォーマット規約。`<type>(<scope>): <subject>` 形式で記述する。

**Type**: `feat` / `fix` / `docs` / `style` / `refactor` / `perf` / `test` / `chore`

**例**:
```
feat(today): 連続達成時の効果音を実装

- FeedbackService に4種類の演出パターンを追加
- streak 判定を FeedbackLevelDeterminer に集約

Closes #15
```

---

## 索引

### あ行
- [アーカイブ](#アーカイブ-archive) — ドメイン
- [アイデアドキュメント](#アイデアドキュメント-idea-document) — 運用
- [演出レベル](#演出レベル-feedbacklevel) — ドメイン

### か行
- [課金プラン](#premium-プラン) — ドメイン

### さ行
- [シェア機能](#シェア機能-report-share) — ドメイン
- [週起点](#週起点-week-start-day) — ドメイン
- [週達成演出](#週達成演出-weekly-achieved-feedback) — ドメイン
- [週目標回数](#週目標回数-weekly-target-count) — ドメイン
- [習慣](#習慣-habit) — ドメイン
- [ステアリングファイル](#ステアリングファイル-steering-file) — 運用

### た行
- [日次記録](#日次記録-daily-record) — ドメイン
- [日付正規化](#日付正規化-date-normalization) — アルゴリズム

### な行
- [永続ドキュメント](#永続ドキュメント-persistent-document) — 運用

### は行
- [ペイウォール](#ペイウォール-paywall) — ドメイン

### ら行
- [レイヤードアーキテクチャ](#レイヤードアーキテクチャ) — アーキテクチャ
- [レポート](#レポート-report) — ドメイン
- [連続](#連続-streak) — ドメイン

### A-Z
- [AdMob (Google Mobile Ads SDK)](#google-mobile-ads-sdk-admob) — 技術
- [AppContainer](#appcontainer) — アーキテクチャ
- [AppError](#apperror) — エラー
- [AppIntent](#appintent) — iOS
- [App Group](#app-group) — 略語
- [App Privacy](#app-privacy--nutrition-label) — iOS
- [ATS](#ats-app-transport-security) — 略語
- [ATT](#att-app-tracking-transparency) — 略語
- [AVFoundation](#avfoundation) — 技術
- [CI / CD](#ci--cd) — 略語
- [Conventional Commits](#conventional-commits) — 運用
- [Core Haptics](#core-haptics) — 技術
- [CRUD](#crud) — 略語
- [Dynamic Type](#dynamic-type) — iOS
- [DI (依存性注入)](#依存性注入-di) — アーキテクチャ
- [EntitlementStatus](#entitlementstatus) — データモデル
- [FeedbackLevelDeterminer](#feedbackleveldeterminer) — アルゴリズム
- [Free プラン](#free-プラン) — ドメイン
- [Given-When-Then](#given-when-then) — テスト
- [HabitGenre](#ジャンル-habitgenre) — ドメイン
- [IDFA](#idfa) — 略語
- [Keychain](#keychain) — iOS
- [KPI / MAU / DAU](#kpi) — 略語
- [@Model](#model) — 技術
- [ModelContainer](#modelcontainer) — 技術
- [MVP](#mvp) — 略語
- [MVVM](#mvvm) — アーキテクチャ
- [@Observable](#observation--observable) — 技術
- [Post-MVP](#post-mvp) — 運用
- [Premium プラン](#premium-プラン) — ドメイン
- [RecordStatus](#記録ステータス-recordstatus) — ステータス
- [Repository](#repository) — アーキテクチャ
- [Sandbox / StoreKit Configuration](#sandbox--storekit-configuration-file) — iOS
- [Service / UseCase](#service--usecase) — アーキテクチャ
- [SPM](#swift-package-manager-spm) — 技術
- [StoreKit 2](#storekit-2) — 技術
- [StreakCalculator](#streakcalculator) — アルゴリズム
- [Swift](#swift) — 技術
- [Swift Charts](#swift-charts) — 技術
- [SwiftData](#swiftdata) — 技術
- [SwiftLint](#swiftlint) — 技術
- [SwiftUI](#swiftui) — 技術
- [swift-format](#swift-format) — 技術
- [TDD](#tdd) — 略語
- [TestFlight](#testflight) — iOS
- [Universal App](#universal-app) — iOS
- [UserDefaults](#userdefaults) — iOS
- [UserSettings](#usersettings) — データモデル
- [ViewModel](#viewmodel) — アーキテクチャ
- [VoiceOver](#voiceover) — iOS
- [WeeklyProgressCalculator](#weeklyprogresscalculator) — アルゴリズム
- [WidgetKit](#widgetkit) — 技術
- [XCTest](#xctest) — 技術
