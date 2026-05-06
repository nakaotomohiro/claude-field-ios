# リポジトリ構造定義書 (Repository Structure Document)

## 全体構造

```
project-root/
├── src/                        # Xcode プロジェクト一式を配置
│   ├── MyApp.xcodeproj/
│   ├── MyApp/                  # App ターゲット (Swift / SwiftUI)
│   │   ├── App/                # @main App、ルーティング、DI
│   │   ├── Features/           # 画面・機能単位の View / ViewModel
│   │   │   ├── Home/
│   │   │   ├── TaskList/
│   │   │   └── Settings/
│   │   ├── Core/
│   │   │   ├── Domain/         # エンティティ、ユースケース、プロトコル
│   │   │   ├── Data/           # Repository 実装、API、DB
│   │   │   └── UI/             # 共通 UI コンポーネント、Modifier
│   │   ├── Resources/
│   │   │   ├── Assets.xcassets/
│   │   │   ├── Localizable.xcstrings
│   │   │   └── Info.plist
│   │   └── Supporting Files/
│   ├── MyAppTests/             # ユニットテスト (XCTest)
│   └── MyAppUITests/           # UI テスト (XCTest UI Testing)
├── docs/                       # プロジェクトドキュメント
├── .steering/                  # 作業単位のドキュメント(タスク管理)
└── .claude/                    # Claude Code の設定とスキル
```

> 規模が拡大した場合は、Feature を **ローカル Swift Package** として `src/Packages/` 以下に切り出す方針を取る。

## ディレクトリ詳細

### src/MyApp/App/

**役割**: アプリのエントリポイント、DI、Routing

**配置ファイル**:
- `MyAppApp.swift`: `@main` エントリ
- `AppDependency.swift`: DI コンテナ・Composition Root
- `AppRouter.swift`: ルーティング(必要なら)

**依存関係**:
- 依存可能: `Features/`, `Core/`
- 依存禁止: なし(最上位)

### src/MyApp/Features/[Feature]/

**役割**: 1 機能に閉じた View / ViewModel / 専用コンポーネント

**配置ファイル**:
- `[Feature]View.swift`: SwiftUI View
- `[Feature]ViewModel.swift`: View の状態を保持
- `Components/`: その Feature 内でのみ使う小さな View

**命名規則**:
- View: `[Feature]View.swift`
- ViewModel: `[Feature]ViewModel.swift`
- Sub-screen: `[Feature]DetailView.swift` のように接尾辞で区別

**依存関係**:
- 依存可能: `Core/Domain`、`Core/UI`
- 依存禁止: 他の `Features/[OtherFeature]`(横断は Service / Domain 経由)

### src/MyApp/Core/Domain/

**役割**: ビジネスルール、ドメインモデル、プロトコル

**配置ファイル**:
- `Models/`: エンティティ (`Task`, `User` ...)
- `UseCases/` または `Services/`: ビジネスロジック
- `Repositories/`: Repository プロトコル定義

**命名規則**:
- 型はすべて UpperCamelCase
- プロトコルは末尾 `Protocol` か、Apple 風に `Repository` のような名詞を使う

**依存関係**:
- 依存可能: なし(最下層)
- 依存禁止: `Features/`、`Core/Data`、`Core/UI`、UIKit、SwiftUI

### src/MyApp/Core/Data/

**役割**: データソースとの実際の入出力

**配置ファイル**:
- `Repositories/[X]RepositoryImpl.swift`
- `API/`: `URLSession` ベースのクライアント、エンドポイント定義
- `Persistence/`: SwiftData / Core Data / Keychain アクセス

**依存関係**:
- 依存可能: `Core/Domain`(プロトコルを実装するため)
- 依存禁止: `Features/`, `Core/UI`

### src/MyApp/Core/UI/

**役割**: 複数 Feature 共通の UI 部品

**配置ファイル**:
- `Components/`: 再利用可能な View
- `Modifiers/`: 共通 ViewModifier
- `Theme/`: カラー、タイポグラフィ定義

**依存関係**:
- 依存可能: SwiftUI のみ
- 依存禁止: `Features/`、`Core/Domain`、`Core/Data`

### src/MyApp/Resources/

**役割**: アセット、ローカライゼーション、設定

**配置ファイル**:
- `Assets.xcassets`: 画像、カラー、AppIcon
- `Localizable.xcstrings` (または `Localizable.strings`): 文字列ローカライズ
- `Info.plist`: バンドル設定、Privacy 文言

### src/MyAppTests/

**役割**: ユニットテスト

**構造**:
```
MyAppTests/
├── Domain/                   # ドメインロジックのテスト
├── Features/                 # ViewModel のテスト
├── Data/                     # Repository / API のテスト
└── Helpers/                  # テスト用ヘルパー、モック
```

**命名規則**:
- パターン: `[テスト対象]Tests.swift`
- 例: `TaskServiceTests.swift`、`TaskListViewModelTests.swift`

### src/MyAppUITests/

**役割**: ユーザーシナリオの E2E テスト (XCTest UI Testing)

**構造**:
```
MyAppUITests/
├── Flows/                    # ユーザーフロー単位のテスト
└── Screens/                  # 画面オブジェクト (Page Object)
```

### docs/ (ドキュメントディレクトリ)

**配置ドキュメント**:
- `product-requirements.md`: プロダクト要求定義書
- `functional-design.md`: 機能設計書
- `architecture.md`: アーキテクチャ設計書
- `repository-structure.md`: リポジトリ構造定義書(本ドキュメント)
- `development-guidelines.md`: 開発ガイドライン
- `glossary.md`: 用語集

## ファイル配置規則

### ソースファイル

| ファイル種別 | 配置先 | 命名規則 | 例 |
|------------|--------|---------|-----|
| SwiftUI View | `Features/[X]/` または `Core/UI/Components/` | `[Name]View.swift` | `TaskListView.swift` |
| ViewModel | `Features/[X]/` | `[Name]ViewModel.swift` | `TaskListViewModel.swift` |
| ドメインモデル | `Core/Domain/Models/` | `[Name].swift` | `Task.swift` |
| プロトコル | `Core/Domain/Repositories/` | `[Name]Repository.swift` | `TaskRepository.swift` |
| 実装 | `Core/Data/Repositories/` | `[Name]RepositoryImpl.swift` | `TaskRepositoryImpl.swift` |
| API クライアント | `Core/Data/API/` | `[Resource]API.swift` | `TaskAPI.swift` |

### テストファイル

| テスト種別 | 配置先 | 命名規則 | 例 |
|-----------|--------|---------|-----|
| ユニット | `MyAppTests/` (本体と同じ階層) | `[対象]Tests.swift` | `TaskServiceTests.swift` |
| UI | `MyAppUITests/Flows/` | `[シナリオ]Tests.swift` | `OnboardingFlowTests.swift` |

### 設定ファイル

| ファイル種別 | 配置先 |
|------------|--------|
| Info.plist | `src/MyApp/Resources/Info.plist` |
| エントイトルメント | `src/MyApp/Resources/MyApp.entitlements` |
| SwiftLint 設定 | リポジトリルート `.swiftlint.yml` |
| swift-format 設定 | リポジトリルート `.swift-format` |

## 命名規則

### ディレクトリ名

- **レイヤー / 種別ディレクトリ**: 複数形 + UpperCamelCase
  - 例: `Features/`, `Repositories/`, `Components/`
- **個別の Feature**: 単数形 + UpperCamelCase
  - 例: `TaskList/`, `Settings/`, `UserProfile/`

> Xcode のグループ名はファイルシステム上のディレクトリ名と一致させる(`Create groups` で参照を作るが命名は揃える)

### ファイル名

- **型ファイル**: 型名と同じ UpperCamelCase
  - 例: `TaskService.swift`, `TaskListView.swift`
- **テストファイル**: `[対象]Tests.swift`
  - 例: `TaskServiceTests.swift`

## 依存関係のルール

### レイヤー間の依存

```
App
 ↓
Features
 ↓
Core/UI    (Features → Core/UI のみ)
 ↓
Core/Domain
 ↑
Core/Data  (Core/Data → Core/Domain のみ)
```

**禁止される依存**:
- `Core/Domain` → `Core/Data` (❌)
- `Core/Domain` → `Features` (❌)
- `Features` → 他の `Features` (❌, 共有は `Core/Domain` 経由)
- `Core/UI` → `Core/Domain` / `Core/Data` (❌)

### Swift import の注意

- `Core/Domain` 内のファイルは `import SwiftUI` を行わない
- `Core/Data` 内のファイルは `import SwiftUI` を行わない

### 循環依存の禁止

```swift
// ❌ 悪い例: 循環依存
// TaskService.swift
import UserService

// UserService.swift
import TaskService
```

**解決策**:

```swift
// ドメイン層に共通プロトコルを抽出
protocol TaskQuerying { ... }
protocol UserQuerying { ... }

struct TaskService: TaskQuerying {
    let userQuerying: UserQuerying  // 具象でなく抽象に依存
}
```

## スケーリング戦略

### 機能の追加

新しい Feature を追加する際:

1. **小規模(画面 1〜2)**: `src/MyApp/Features/<NewFeature>/` を作成
2. **中規模**: `Features/<NewFeature>/` 配下にサブディレクトリ(`Components/`, `Subscreens/`)
3. **大規模 / 横断的**: ローカル Swift Package として `src/Packages/<Feature>/` に分離

### ファイルサイズの管理

**ファイル分割の目安**:
- 1 ファイル: 300 行以下を推奨
- 300〜500 行: 責務分割を検討
- 500 行以上: 分割を強く推奨(View / ViewModel / Components など)

## Xcode 固有の運用ルール

- グループ作成は **Create groups** を使い、フォルダ参照(青)は基本的に使わない
- 新規ファイルを Claude が追加した場合、`.pbxproj` への登録は Xcode 側で行う(または `xcodegen` 等を導入する場合は別途規定)
- スキームは共有(`Shared`)を有効にし、CI / Claude が利用できるようにする
- ターゲットメンバーシップ: 共通コードは Library ターゲットや Swift Package に切り出して両ターゲット(本体 / Tests)から利用する

## 特殊ディレクトリ

### .steering/ (ステアリングファイル)

**役割**: 特定の開発作業における「今回何をするか」を定義

**構造**:
```
.steering/
└── [YYYYMMDD]-[task-name]/
    ├── requirements.md
    ├── design.md
    └── tasklist.md
```

**命名規則**: `20260115-add-user-profile`

### .claude/ (Claude Code 設定)

```
.claude/
├── commands/                # スラッシュコマンド
├── skills/                  # タスクモード別スキル
└── agents/                  # サブエージェント定義
```

## 除外設定

### .gitignore

```
# Xcode
xcuserdata/
*.xcuserstate
build/
DerivedData/

# SPM
.swiftpm/
.build/
Package.resolved

# Provisioning
*.mobileprovision
*.p12

# Steering / Claude
.steering/*
!.steering/.gitkeep
.claude/settings.local.json

# OS
.DS_Store
```
