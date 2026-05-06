# リポジトリ構造定義書作成ガイド (iOS / Xcode 前提)

## 基本原則

### 1. 役割の明確化

各ディレクトリは単一の明確な役割を持つべきです。

**悪い例**:
```
src/MyApp/
├── Stuff/         # 曖昧
├── Misc/          # 雑多
└── Utils/         # 汎用的すぎる
```

**良い例**:
```
src/MyApp/
├── Features/      # 画面 / 機能単位の View / ViewModel
├── Core/
│   ├── Domain/    # エンティティ・ユースケース・プロトコル
│   ├── Data/      # Repository 実装・API・DB
│   └── UI/        # 共通 UI コンポーネント
└── Resources/     # アセット、ローカライズ
```

### 2. レイヤー分離の徹底

アーキテクチャのレイヤー構造をディレクトリ構造に反映させます。

```
src/MyApp/
├── App/                # @main / DI / Routing
├── Features/           # View / ViewModel
├── Core/
│   ├── UI/             # 共通 SwiftUI コンポーネント
│   ├── Domain/         # ドメインモデル / プロトコル
│   └── Data/           # Repository 実装 / API / DB
└── Resources/
```

### 3. 機能ベースの分割を優先

レイヤーで切るだけでなく、Feature 単位の凝集度を高めます。Feature 配下に `View`, `ViewModel`, 専用 `Components` を置くと、機能の追加・削除が容易になります。

```
Features/
├── Home/
│   ├── HomeView.swift
│   ├── HomeViewModel.swift
│   └── Components/
│       └── HomeBannerView.swift
└── TaskList/
    ├── TaskListView.swift
    ├── TaskListViewModel.swift
    └── Components/
        └── TaskRow.swift
```

## ディレクトリ構造の設計

### 平坦すぎる構造を避ける

```
// ❌ 悪い例: 平坦
src/MyApp/
├── HomeView.swift
├── HomeViewModel.swift
├── TaskListView.swift
├── TaskListViewModel.swift
├── TaskService.swift
├── TaskRepository.swift
└── User.swift

// ✅ 良い例: Feature とレイヤーで構造化
src/MyApp/
├── Features/
│   ├── Home/
│   │   ├── HomeView.swift
│   │   └── HomeViewModel.swift
│   └── TaskList/
│       ├── TaskListView.swift
│       └── TaskListViewModel.swift
└── Core/
    ├── Domain/
    │   ├── Models/
    │   │   ├── Task.swift
    │   │   └── User.swift
    │   └── Repositories/
    │       └── TaskRepository.swift
    └── Data/
        └── Repositories/
            └── TaskRepositoryImpl.swift
```

### テストディレクトリの配置

Xcode のテストターゲットは別ディレクトリに分けるのが一般的です。

```
src/
├── MyApp/                  # 本体
├── MyAppTests/             # ユニットテスト
└── MyAppUITests/           # UI テスト
```

理由:
- Xcode のテストターゲットの構造に自然に合致する
- ビルドからテストコードを除外しやすい
- テスト用ヘルパーをテストターゲットに閉じ込められる

## 命名規則のベストプラクティス

### ディレクトリ名の原則

**1. UpperCamelCase を使う(Xcode の慣習に合わせる)**
```
✅ Features/, Components/, ViewModels/
❌ features/, components/
```

**2. 役割が明確な名前**
```
✅ Repositories/    # データアクセス層
✅ ViewModels/      # ViewModel 群
❌ Utils/           # 汎用的すぎる
❌ Helpers/         # 曖昧
```

### ファイル名の原則

**1. 型ファイル: 型名と同名 (UpperCamelCase)**
```swift
// TaskService.swift
struct TaskService { ... }

// TaskListView.swift
struct TaskListView: View { ... }
```

**2. 1 ファイル 1 主要型を基本に**
- 関連する小さな enum / 型は同ファイル内に置いてよい
- 別の主要型は別ファイルに分ける

**3. テストファイル: `[対象]Tests.swift`**
```swift
// TaskServiceTests.swift
final class TaskServiceTests: XCTestCase { ... }
```

## 依存関係の管理

### レイヤー間の依存ルール

```swift
// ✅ 良い例: 上位 → 下位
// TaskListView.swift (Features)
import Core   // OK

struct TaskListView: View {
    let viewModel: TaskListViewModel
    var body: some View { ... }
}

// ❌ 悪い例: 下位 → 上位
// TaskService.swift (Core/Domain)
import SwiftUI                      // ❌ Domain で SwiftUI を import しない
import struct MyApp.TaskListView    // ❌ Feature を逆参照しない
```

### Feature 間の直接依存を避ける

```swift
// ❌ 悪い例: Feature が他の Feature に依存
// Features/TaskList/TaskListViewModel.swift
import struct MyApp.SettingsView   // ❌

// ✅ 良い例: Domain / Service を介する
// Features/TaskList/TaskListViewModel.swift
@MainActor
final class TaskListViewModel {
    let preferences: PreferencesProtocol  // Domain 抽象に依存
}
```

### 循環依存の回避

**問題のあるコード**:
```swift
// TaskService.swift
import UserService

// UserService.swift
import TaskService   // 循環
```

**解決策: 共通の抽象を抽出する**
```swift
// Core/Domain/Protocols.swift
protocol UserQuerying { func find(id: UUID) async throws -> User }

// TaskService.swift
struct TaskService { let userQuerying: UserQuerying }

// UserService.swift
struct UserService: UserQuerying { ... }
```

## Xcode プロジェクトとの整合性

### グループとフォルダ参照

- 新規ファイルは **"Create groups"** で追加する(黄色いフォルダ)
- ファイルシステム上のディレクトリ名と Xcode グループ名を **常に一致** させる
- フォルダ参照(青)は Resources など特定用途のみで使う

### ターゲットメンバーシップ

- 本体ターゲットに属するファイルとテストターゲットのファイルは明確に分離
- 共通コード(モックや fixture)は別の Library ターゲットに切り出すか、テストターゲットの `Helpers/` に置く

## スケーリング戦略

### 推奨構造(MVVM + Feature)

```
src/MyApp/
├── App/
│   ├── MyAppApp.swift
│   └── AppDependency.swift
├── Features/
│   ├── Home/
│   ├── TaskList/
│   └── Settings/
├── Core/
│   ├── Domain/
│   │   ├── Models/
│   │   ├── UseCases/
│   │   └── Repositories/
│   ├── Data/
│   │   ├── Repositories/
│   │   ├── API/
│   │   └── Persistence/
│   └── UI/
│       ├── Components/
│       └── Theme/
└── Resources/
    ├── Assets.xcassets
    └── Localizable.xcstrings
```

### Swift Package による分離のタイミング

**分離を検討する兆候**:
1. 1 つの Feature ディレクトリに 15 ファイル以上溜まった
2. 機能を独立してテスト・配布したい
3. ビルド時間を短縮したい(モジュール単位で並列ビルド)
4. 別アプリ・社内 SDK との共有を見据えたい

**分離例**:
```
src/
├── MyApp.xcodeproj
├── MyApp/                       # 本体 App
└── Packages/
    ├── CoreDomain/              # 共有ドメインを Swift Package 化
    ├── FeatureTaskList/         # Feature を Swift Package 化
    └── FeatureSettings/
```

## 設定ファイルの配置

### リポジトリルート
- `.swiftlint.yml`: SwiftLint 設定
- `.swift-format`: swift-format 設定
- `Package.swift`(SPM プロジェクトの場合)
- `.gitignore`

### `src/MyApp/Resources/`
- `Assets.xcassets`: 画像・カラー・AppIcon
- `Localizable.xcstrings` / `Localizable.strings`
- `Info.plist`
- `MyApp.entitlements`

## ドキュメント配置

### プロジェクトルート
- `README.md`
- `LICENSE`

### docs/
- `product-requirements.md`
- `functional-design.md`
- `architecture.md`
- `repository-structure.md`(本ドキュメント)
- `development-guidelines.md`
- `glossary.md`

### ソースコード内
- ドキュメンテーションコメント(`///`)で関数・型を説明

## チェックリスト

- [ ] 各ディレクトリの役割が明確に定義されている
- [ ] レイヤー構造(App / Features / Core/UI / Core/Domain / Core/Data)がディレクトリに反映されている
- [ ] Feature 単位の凝集度が高い構造になっている
- [ ] 命名規則が UpperCamelCase で一貫している
- [ ] テストターゲットの構造が決まっている(`MyAppTests` / `MyAppUITests`)
- [ ] Xcode のグループ名とファイルシステムが一致している
- [ ] 依存関係のルール(レイヤー間 / Feature 間 / 循環禁止)が明記されている
- [ ] スケーリング戦略(Feature 追加 / Swift Package 化のタイミング)が定義されている
- [ ] 共通 UI / 共有コードの配置ルールが定義されている
- [ ] 設定ファイル(`.swiftlint.yml` 等)の置き場所が明記されている
- [ ] ドキュメントの配置場所が明確である
