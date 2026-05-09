# リポジトリ構造定義書 (Repository Structure Document)

> 本書は `docs/architecture.md` で定義されたレイヤー構造とモジュール分割戦略を、
> 実際の Xcode プロジェクトのディレクトリ配置・命名規則・依存関係ルールとして確定する。
> Xcode プロジェクト名は `Daily Actions`（リポジトリ初期コミット時点で `src/Daily Actions/` 配下に作成済み）。

## 全体構造

```
claude-field-ios/                       # リポジトリルート
├── README.md
├── CLAUDE.md                            # プロジェクトメモリ
├── .gitignore
├── .swiftlint.yml                       # SwiftLint 設定
├── .swift-format                        # swift-format 設定
├── docs/                                # 永続的ドキュメント
│   ├── ideas/                           # アイデア・壁打ち（雑多）
│   │   └── habit-tracker-concept.md
│   ├── product-requirements.md
│   ├── functional-design.md
│   ├── architecture.md
│   ├── repository-structure.md          # 本ドキュメント
│   ├── development-guidelines.md
│   └── glossary.md
├── .steering/                           # 作業単位ドキュメント（タスク管理）
│   └── [YYYYMMDD]-[task-name]/
│       ├── requirements.md
│       ├── design.md
│       └── tasklist.md
├── .claude/                             # Claude Code 設定
│   ├── commands/                        # スラッシュコマンド
│   ├── skills/                          # タスクモード別スキル
│   └── agents/                          # サブエージェント定義
└── src/                                 # Xcode プロジェクト一式
    └── Daily Actions/                   # Xcode プロジェクトルート
        ├── Daily Actions.xcodeproj/
        ├── Daily Actions/                # App ターゲット
        │   ├── App/                      # @main / DI / Routing
        │   ├── Features/                 # 機能単位の View / ViewModel
        │   ├── Core/                     # ドメイン・サービス・リポジトリ・モデル
        │   ├── Shared/                   # 共通 UI / Extensions / Theme
        │   └── Resources/                # アセット・ローカライズ・サウンド
        ├── Daily ActionsTests/           # ユニットテスト
        └── Daily ActionsUITests/         # UI テスト
```

> **MVP 段階では単一 Xcode App ターゲットに集約する**（理由は `architecture.md` 参照）。
> Feature 数や規模が拡大した場合に `src/Daily Actions/Packages/` へローカル Swift Package として切り出す方針。

---

## App ターゲット内ディレクトリ構造

```
src/Daily Actions/Daily Actions/
├── App/                                 # アプリのエントリポイント・DI・Routing
│   ├── Daily_ActionsApp.swift           # @main App
│   ├── RootView.swift                   # TabView + Onboarding ゲート
│   ├── AppContainer.swift               # DI コンテナ
│   └── AppContainer+Environment.swift   # @Environment(\.container) 定義
├── Features/                            # 画面・機能単位の View / ViewModel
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
├── Core/                                # ドメイン層 + データ層
│   ├── Models/                          # ドメインモデル
│   │   ├── Habit.swift
│   │   ├── DailyRecord.swift
│   │   ├── HabitGenre.swift
│   │   ├── RecordStatus.swift
│   │   ├── WeekStartDay.swift
│   │   ├── UserSettings.swift
│   │   └── EntitlementStatus.swift
│   ├── Domain/                          # 純粋ドメインロジック（依存なし）
│   │   ├── StreakCalculator.swift
│   │   ├── FeedbackLevelDeterminer.swift
│   │   ├── WeeklyProgressCalculator.swift
│   │   └── DateNormalizer.swift
│   ├── Services/                        # ビジネスロジック・外部 SDK ラップ
│   │   ├── HabitServiceProtocol.swift
│   │   ├── HabitService.swift
│   │   ├── RecordServiceProtocol.swift
│   │   ├── RecordService.swift
│   │   ├── ReportServiceProtocol.swift
│   │   ├── ReportService.swift
│   │   ├── FeedbackServiceProtocol.swift
│   │   ├── FeedbackService.swift
│   │   ├── EntitlementServiceProtocol.swift
│   │   ├── EntitlementService.swift
│   │   ├── AdServiceProtocol.swift
│   │   ├── AdService.swift
│   │   ├── NotificationServiceProtocol.swift
│   │   ├── NotificationService.swift
│   │   ├── ShareServiceProtocol.swift
│   │   └── ShareService.swift
│   ├── Repositories/                    # データソース I/O
│   │   ├── HabitRepositoryProtocol.swift
│   │   ├── HabitRepository.swift
│   │   ├── DailyRecordRepositoryProtocol.swift
│   │   ├── DailyRecordRepository.swift
│   │   ├── UserSettingsRepositoryProtocol.swift
│   │   ├── UserSettingsRepository.swift
│   │   ├── EntitlementRepositoryProtocol.swift
│   │   └── EntitlementRepository.swift
│   └── Errors/
│       └── AppError.swift
├── Shared/                              # 横断利用の UI / Extensions
│   ├── Components/                      # 複数 Feature 横断 UI
│   │   ├── EmptyStateView.swift
│   │   ├── BannerAdView.swift
│   │   ├── PaywallCTAView.swift
│   │   ├── CelebrationView.swift
│   │   └── StreakBadge.swift
│   ├── Modifiers/                       # 共通 ViewModifier
│   │   └── CardStyle.swift
│   ├── Theme/                           # デザイントークン
│   │   ├── Colors.swift                 // Asset Catalog の参照ラッパ
│   │   ├── Spacing.swift
│   │   └── Typography.swift
│   └── Extensions/
│       ├── Date+Normalize.swift
│       ├── Calendar+WeekRange.swift
│       └── Color+Genre.swift
└── Resources/                           # 非ソース資源
    ├── Assets.xcassets/
    │   ├── AccentColor.colorset
    │   ├── AppIcon.appiconset
    │   └── Genre*.colorset              # 6ジャンル分のカラーアセット
    ├── Sounds/                          # 効果音（4種類）
    │   ├── done_base.caf
    │   ├── done_streak2.caf
    │   ├── done_streak5.caf
    │   └── done_weekly.caf
    ├── Localizable.xcstrings            # 文字列カタログ（日本語）
    ├── Daily Actions.entitlements
    └── Info.plist
```

---

## ディレクトリ詳細

### `App/`

**役割**: アプリのエントリポイント、依存性注入、ルーティング

**配置ファイル**:
- `Daily_ActionsApp.swift`: `@main` エントリポイント。`ModelContainer` を作成し、`AppContainer` を構築して `@Environment` 注入
- `RootView.swift`: TabView と Onboarding 表示ゲート
- `AppContainer.swift`: 全 Service / Repository を保持する DI コンテナ
- `AppContainer+Environment.swift`: `@Environment(\.container)` のキー定義

**依存可能**: `Features/`, `Core/`, `Shared/`
**依存禁止**: なし（最上位）

### `Features/[Feature]/`

**役割**: 1機能に閉じた View / ViewModel と専用コンポーネント

**配置パターン**:
```
[Feature]/
├── [Feature]View.swift          # SwiftUI View
├── [Feature]ViewModel.swift     # @Observable な ViewModel
└── Components/                  # その Feature 内でしか使わない小さな View
```

**依存可能**: `Core/Models/`, `Core/Services/`（プロトコル経由）, `Shared/`
**依存禁止**:
- 他の `Features/[OtherFeature]/`（横断は Service 経由）
- `Core/Repositories/` への直接アクセス（Service 経由のみ）

### `Core/Models/`

**役割**: ドメインモデル（SwiftData の `@Model` クラス、`enum`、`struct`）

**ルール**:
- 1ファイル1主要型（小さな関連 enum は同居可）
- `import SwiftUI` 禁止（純粋なデータ構造に保つ）

**依存可能**: Foundation のみ（SwiftData は `Habit`/`DailyRecord` のみで利用）
**依存禁止**: SwiftUI、UIKit、`Features/`、`Core/Services/`、`Core/Repositories/`

### `Core/Domain/`

**役割**: 副作用のない純粋ドメインロジック

**ルール**:
- すべて `struct` の純粋関数として実装（テスト容易性のため）
- 状態を持たない
- I/O 禁止（時刻取得や乱数等は引数で受け取る）

**配置例**:
- `StreakCalculator.swift`: 連続日数の算出
- `FeedbackLevelDeterminer.swift`: 演出レベル判定
- `WeeklyProgressCalculator.swift`: 週間達成率の集計
- `DateNormalizer.swift`: 当日 0 時への正規化

**依存可能**: Foundation、`Core/Models/`
**依存禁止**: SwiftUI、UIKit、`Features/`、`Core/Services/`、`Core/Repositories/`

### `Core/Services/`

**役割**: ビジネスロジック、外部 SDK のラップ、複数 Repository の調整

**ファイル分割ルール**:
- プロトコルと実装は別ファイル: `[X]ServiceProtocol.swift` と `[X]Service.swift`
- 1 Service ＝ 1 ドメイン責務（記録 / 習慣 / レポート / 課金 / 広告 等）

**依存可能**: `Core/Models/`, `Core/Domain/`, `Core/Repositories/`（プロトコル経由）, システム SDK
**依存禁止**: SwiftUI、UIKit、`Features/`

### `Core/Repositories/`

**役割**: SwiftData / UserDefaults / Keychain への入出力。クエリと永続化に閉じる

**ファイル分割ルール**:
- プロトコルと実装は別ファイル: `[X]RepositoryProtocol.swift` と `[X]Repository.swift`

**依存可能**: `Core/Models/`、永続化フレームワーク（SwiftData / Foundation / Security）
**依存禁止**: SwiftUI、UIKit、`Features/`、`Core/Services/`

### `Core/Errors/`

**役割**: アプリ全体で利用するエラー型

**ファイル**:
- `AppError.swift`: `LocalizedError` 準拠の統一エラー型

### `Shared/`

**役割**: Feature 横断の共通コンポーネント・拡張

**サブディレクトリ**:
- `Components/`: 複数 Feature で使う SwiftUI コンポーネント
- `Modifiers/`: 共通 `ViewModifier`
- `Theme/`: デザイントークン（カラー・余白・タイポグラフィ）
- `Extensions/`: 標準型への拡張

**依存可能**: SwiftUI、Foundation、`Core/Models/`（モデルを描画する Component に限り）
**依存禁止**: `Features/`, `Core/Services/`, `Core/Repositories/`

### `Resources/`

**役割**: アセット、ローカライズ、効果音、設定ファイル

**配置ファイル**:
- `Assets.xcassets`: AppIcon、AccentColor、ジャンルカラー（6色）
- `Sounds/`: 4種類の効果音（`.caf` 形式）
- `Localizable.xcstrings`: 日本語文字列（Post-MVP で英語追加）
- `Info.plist`: バンドル設定、Privacy 文言、AdMob 設定
- `Daily Actions.entitlements`: Capabilities（Post-MVP で App Group 追加）

---

## テスト構造

### `Daily ActionsTests/`（ユニットテスト）

```
Daily ActionsTests/
├── Domain/                              # 純粋ドメインロジックのテスト（最重点）
│   ├── StreakCalculatorTests.swift
│   ├── FeedbackLevelDeterminerTests.swift
│   └── WeeklyProgressCalculatorTests.swift
├── Services/                            # Service 層のテスト
│   ├── HabitServiceTests.swift
│   ├── RecordServiceTests.swift
│   ├── ReportServiceTests.swift
│   └── EntitlementServiceTests.swift
├── Repositories/                        # SwiftData in-memory での I/O テスト
│   ├── HabitRepositoryTests.swift
│   └── DailyRecordRepositoryTests.swift
├── ViewModels/                          # ViewModel の状態遷移テスト
│   ├── TodayViewModelTests.swift
│   ├── HabitFormViewModelTests.swift
│   └── ReportViewModelTests.swift
└── Helpers/                             # テスト共通のヘルパー・モック
    ├── ModelContainerFactory.swift      // in-memory ModelContainer
    ├── MockHabitService.swift
    ├── MockRecordService.swift
    ├── MockEntitlementService.swift
    ├── MockFeedbackService.swift
    ├── MockHabitRepository.swift
    ├── MockDailyRecordRepository.swift
    └── HabitFixture.swift               // テスト用ファクトリ
```

### `Daily ActionsUITests/`（UI テスト）

```
Daily ActionsUITests/
├── Flows/                               # ユーザーフロー単位
│   ├── OnboardingFlowTests.swift
│   ├── HabitRegistrationFlowTests.swift
│   ├── DailyRecordingFlowTests.swift
│   ├── PaywallFlowTests.swift
│   └── ReportFlowTests.swift
├── Screens/                             # Page Object パターン
│   ├── TodayScreen.swift
│   ├── HabitFormScreen.swift
│   ├── ReportScreen.swift
│   └── SettingsScreen.swift
└── Helpers/
    └── AppLauncher.swift                // 起動オプション制御
```

---

## ファイル配置規則

### ソースファイル

| 種別 | 配置先 | 命名規則 | 例 |
|------|--------|---------|-----|
| SwiftUI View（画面） | `Features/[X]/` | `[Name]View.swift` | `TodayView.swift` |
| SwiftUI View（共通） | `Shared/Components/` | `[Name]View.swift` | `EmptyStateView.swift` |
| SwiftUI View（Feature 内） | `Features/[X]/Components/` | `[Name]View.swift` または `[Name].swift` | `HabitRow.swift` |
| ViewModel | `Features/[X]/` | `[Name]ViewModel.swift` | `TodayViewModel.swift` |
| ドメインモデル | `Core/Models/` | `[Name].swift` | `Habit.swift` |
| ドメインロジック | `Core/Domain/` | `[Name].swift` | `StreakCalculator.swift` |
| Service プロトコル | `Core/Services/` | `[Name]ServiceProtocol.swift` | `HabitServiceProtocol.swift` |
| Service 実装 | `Core/Services/` | `[Name]Service.swift` | `HabitService.swift` |
| Repository プロトコル | `Core/Repositories/` | `[Name]RepositoryProtocol.swift` | `HabitRepositoryProtocol.swift` |
| Repository 実装 | `Core/Repositories/` | `[Name]Repository.swift` | `HabitRepository.swift` |
| エラー型 | `Core/Errors/` | `[Name].swift` | `AppError.swift` |
| Extension | `Shared/Extensions/` | `[Type]+[Concern].swift` | `Date+Normalize.swift` |

### テストファイル

| 種別 | 配置先 | 命名規則 |
|------|--------|---------|
| ユニットテスト | `Daily ActionsTests/[Layer]/` | `[対象]Tests.swift` |
| UI テスト | `Daily ActionsUITests/Flows/` | `[Scenario]FlowTests.swift` |
| Page Object | `Daily ActionsUITests/Screens/` | `[Screen]Screen.swift` |
| モック | `Daily ActionsTests/Helpers/` | `Mock[ProtocolName].swift` |
| Fixture | `Daily ActionsTests/Helpers/` | `[Type]Fixture.swift` |

### 設定ファイル

| 種別 | 配置先 |
|------|--------|
| `Info.plist` | `src/Daily Actions/Daily Actions/Resources/Info.plist` |
| Entitlements | `src/Daily Actions/Daily Actions/Resources/Daily Actions.entitlements` |
| SwiftLint 設定 | リポジトリルート `.swiftlint.yml` |
| swift-format 設定 | リポジトリルート `.swift-format` |
| `.gitignore` | リポジトリルート |

---

## 命名規則

### ディレクトリ名

- **レイヤー / 種別ディレクトリ**: 複数形 + UpperCamelCase
  - 例: `Features/`, `Components/`, `Repositories/`, `Services/`
- **個別の Feature**: 単数形 + UpperCamelCase
  - 例: `Today/`, `HabitForm/`, `Settings/`, `Paywall/`

### ファイル名

- **型ファイル**: 型名と同じ UpperCamelCase
  - 例: `Habit.swift` → `final class Habit`
- **プロトコルファイル**: `[Name]Protocol.swift`（具象実装と分離するため接尾辞付き）
- **Extension ファイル**: `[Type]+[Concern].swift`
  - 例: `Date+Normalize.swift`, `Calendar+WeekRange.swift`
- **テストファイル**: `[対象]Tests.swift`

### 型名

| 種別 | 命名 | 例 |
|------|------|-----|
| SwiftUI View | `[Name]View` | `TodayView`, `HabitRow` ※ Row は例外的に View suffix 省略 |
| ViewModel | `[Name]ViewModel` | `TodayViewModel` |
| Service プロトコル | `[Name]ServiceProtocol` | `HabitServiceProtocol` |
| Service 具象 | `[Name]Service` | `HabitService` |
| Repository プロトコル | `[Name]RepositoryProtocol` | `HabitRepositoryProtocol` |
| Repository 具象 | `[Name]Repository` | `HabitRepository` |
| ドメインロジック | `[Name]Calculator` / `[Name]Determiner` 等の動詞句 | `StreakCalculator` |
| エラー型 | `AppError` または `[Domain]Error` | `AppError` |

> **注**: `HabitRow` のようにそれ自身が「行」を表す名詞である場合、`View` 接尾辞を省略する。判断に迷ったら `View` を付ける。

---

## 依存関係のルール

### レイヤー間の依存（一方向）

```
App
 ↓
Features ─────────────────────┐
 ↓                            │
Shared (UI Components)        │
 ↓                            │
Core/Models  ←────  Core/Domain  ←────  Core/Services  ←────  Core/Repositories
```

**許可される依存**:
- `App` → 全レイヤー
- `Features` → `Core/Models`, `Core/Services`（プロトコル経由）, `Shared`
- `Core/Services` → `Core/Domain`, `Core/Models`, `Core/Repositories`（プロトコル経由）
- `Core/Repositories` → `Core/Models`、永続化フレームワーク
- `Core/Domain` → `Core/Models` のみ
- `Shared` → `Core/Models`（描画用）, SwiftUI, Foundation

**禁止される依存**:
- `Core/Domain` / `Core/Models` → `Core/Services` / `Core/Repositories` / `Features` ❌
- `Core/Domain` / `Core/Models` → SwiftUI / UIKit ❌
- `Core/Repositories` → `Core/Services` ❌（同レベルでも逆方向は禁止）
- `Features/[A]` → `Features/[B]` ❌（横断は Service 経由）
- `Shared` → `Core/Services` / `Core/Repositories` / `Features` ❌

### Swift import の注意

- `Core/Models/` 配下: `import SwiftUI` 禁止（`Color` を扱いたい場合は `Shared/Theme/Colors.swift` 経由）
- `Core/Domain/` / `Core/Services/` / `Core/Repositories/` 配下: `import SwiftUI` 禁止
- `Features/` 配下: `import SwiftUI` OK、ただし他 Feature の View / ViewModel を import しない

### 循環依存の禁止

Service 同士で双方向参照が必要になった場合は、共通の抽象（プロトコル）を `Core/Services/` 配下に切り出して依存方向を一方向に保つ。

---

## Xcode プロジェクトとの整合性

- 新規ファイルは Xcode で **"Create groups"**（黄色フォルダ）として追加し、ファイルシステム上のディレクトリ名と一致させる
- フォルダ参照（青フォルダ）は `Resources/Sounds/` のみで使用（バンドル内への一括コピーが必要なため）
- スキームは `Daily Actions`（既定）を **Shared** に設定し、CI / 他開発者が利用可能にする
- ターゲットメンバーシップ:
  - 本体ファイルは `Daily Actions` ターゲットのみ
  - テスト用ヘルパーは `Daily ActionsTests` / `Daily ActionsUITests` に配置し、本体ターゲットに含めない
  - モック用に本体プロトコルを参照する場合は `@testable import Daily_Actions` を使用

> **重要**: Xcode のプロジェクト名にスペースを含むため、Swift モジュール名は `Daily_Actions`（アンダースコア）になる。`@testable import` は `Daily_Actions` で行う。

---

## スケーリング戦略

### 機能の追加

| 規模 | 対応 |
|------|------|
| 画面 1〜2 | `Features/[NewFeature]/` ディレクトリを追加し、View / ViewModel を配置 |
| 画面 3 以上 + 専用コンポーネント | `Features/[NewFeature]/Components/` を追加 |
| 横断的 / 大規模 | `src/Daily Actions/Packages/[NewFeature]/` にローカル Swift Package として分離 |

### Swift Package 化の判断基準

以下のいずれかに該当したら検討:
- フルビルド時間が **60 秒** を超える
- Swift ファイル総数が **200** を超える
- 1 Feature ディレクトリのファイル数が **15** を超える
- ウィジェット / Apple Watch / iCloud 同期等で複数ターゲットが共有するコードが発生

### Widget ターゲット追加（Post-MVP）

```
src/Daily Actions/
├── Daily Actions/                       # 既存
├── Daily ActionsWidget/                 # 新規追加（Widget Extension）
│   ├── Daily_ActionsWidgetBundle.swift
│   ├── TodayWidget.swift
│   └── Intents/
│       └── ToggleDoneIntent.swift
└── Shared (Swift Package or shared sources)
```

App Group `group.com.[organization].dailyactions` で SwiftData ストアを共有する。

---

## 特殊ディレクトリ

### `.steering/` （ステアリングファイル）

特定の開発作業における「今回何をするか」を定義。

```
.steering/
└── [YYYYMMDD]-[task-name]/
    ├── requirements.md      # 今回の要求内容
    ├── design.md            # 実装アプローチ
    └── tasklist.md          # 具体的なタスクリスト
```

**命名例**: `20260520-add-streak-celebration/`

### `.claude/` （Claude Code 設定）

```
.claude/
├── commands/                # スラッシュコマンド (.md)
├── skills/                  # タスクモード別スキル
│   ├── prd-writing/
│   ├── functional-design/
│   ├── architecture-design/
│   ├── repository-structure/
│   ├── development-guidelines/
│   ├── glossary-creation/
│   ├── add-feature/
│   ├── review-docs/
│   ├── setup-project/
│   └── steering/
└── agents/                  # サブエージェント定義
```

---

## 除外設定（`.gitignore`）

```
# Xcode
xcuserdata/
*.xcuserstate
build/
DerivedData/
*.xcscheme.icloud

# SPM
.swiftpm/
.build/
Package.resolved

# Provisioning / Signing
*.mobileprovision
*.p12
*.cer

# Steering / Claude
.steering/*
!.steering/.gitkeep
.claude/settings.local.json

# OS
.DS_Store
Thumbs.db

# Editor
.vscode/
.idea/

# Test results
*.xcresult/
```

> ステアリングファイルは作業ごとに作成・破棄されるため、`.steering/.gitkeep` のみコミット対象とし、配下の作業ディレクトリはローカル運用とする。

---

## 配置チェックリスト

新規ファイルを追加する際、以下を満たしているか確認する:

- [ ] 適切なレイヤー（`App` / `Features` / `Core/[X]` / `Shared`）に配置されている
- [ ] ファイル名と主要型名が一致している（UpperCamelCase）
- [ ] 1ファイル1主要型を保っている
- [ ] 依存方向ルールに違反していない（特に `Core/Domain` / `Core/Models` への逆参照）
- [ ] テストファイルが対応する `Daily ActionsTests/[Layer]/` に配置されている
- [ ] Xcode プロジェクト（`.pbxproj`）に追加されている
- [ ] ターゲットメンバーシップが正しい（テスト用は `*Tests` ターゲットのみ）
