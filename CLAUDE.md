# プロジェクトメモリ

## 技術スタック

- 開発環境: macOS + Xcode 15+
- 言語: Swift 5.x
- UIフレームワーク: SwiftUI（必要に応じてUIKitを併用）
- 最低サポートOS: iOS 16+ （プロジェクトで個別に決定）
- パッケージ管理: Swift Package Manager (SPM)
- テストフレームワーク: XCTest
- リント: SwiftLint
- フォーマッタ: swift-format（または SwiftFormat）
- 設計パターン: MVVM をデフォルト想定（必要に応じて Clean Architecture / TCA を検討）

## リポジトリ構造の前提

- `src/` 配下に Xcode プロジェクトを配置する
  - 例: `src/MyApp.xcodeproj`、`src/MyApp/`、`src/MyAppTests/`、`src/MyAppUITests/`
- このリポジトリをクローン後、ユーザーが Xcode から `src/` 配下にプロジェクトを作成する
- Xcode のデフォルト構成（App ターゲット + Tests ターゲット + UITests ターゲット）を出発点とする

## スペック駆動開発の基本原則

### 基本フロー

1. **ドキュメント作成**: 永続ドキュメント(`docs/`)で「何を作るか」を定義
2. **作業計画**: ステアリングファイル(`.steering/`)で「今回何をするか」を計画
3. **実装**: tasklist.mdに従って実装し、進捗を随時更新
4. **検証**: テストと動作確認（Xcode シミュレータでの確認を含む）
5. **更新**: 必要に応じてドキュメント更新

### 重要なルール

#### ドキュメント作成時

**1ファイルずつ作成し、必ずユーザーの承認を得てから次に進む**

承認待ちの際は、明確に伝える:
```
「[ドキュメント名]の作成が完了しました。内容を確認してください。
承認いただけたら次のドキュメントに進みます。」
```

#### 実装前の確認

新しい実装を始める前に、必ず以下を確認:

1. CLAUDE.mdを読む
2. 関連する永続ドキュメント(`docs/`)を読む
3. Grepで既存の類似実装(`src/` 配下の Swift コード)を検索
4. 既存パターン(命名・MVVM の責務分割・SwiftUI の View 構成)を理解してから実装開始

#### ステアリングファイル管理

作業ごとに `.steering/[YYYYMMDD]-[タスク名]/` を作成:

- `requirements.md`: 今回の要求内容
- `design.md`: 実装アプローチ
- `tasklist.md`: 具体的なタスクリスト

命名規則: `20260115-add-user-profile` 形式

#### ステアリングファイルの管理

**作業計画・実装・検証時は`steering`スキルを使用してください。**

- **作業計画時**: `Skill('steering')`でモード1(ステアリングファイル作成)
- **実装時**: `Skill('steering')`でモード2(実装とtasklist.md更新管理)
- **検証時**: `Skill('steering')`でモード3(振り返り)

詳細な手順と更新管理のルールはsteeringスキル内に定義されています。

## ディレクトリ構造

### 永続的ドキュメント(`docs/`)

アプリケーション全体の「何を作るか」「どう作るか」を定義:

#### 下書き・アイデア（`docs/ideas/`）
- 壁打ち・ブレインストーミングの成果物
- 技術調査メモ
- 自由形式（構造化は最小限）
- `/setup-project`実行時に自動的に読み込まれる

#### 正式版ドキュメント
- **product-requirements.md** - プロダクト要求定義書
- **functional-design.md** - 機能設計書
- **architecture.md** - 技術仕様書
- **repository-structure.md** - リポジトリ構造定義書
- **development-guidelines.md** - 開発ガイドライン
- **glossary.md** - ユビキタス言語定義

### 作業単位のドキュメント(`.steering/`)

特定の開発作業における「今回何をするか」を定義:

- `requirements.md`: 今回の作業の要求内容
- `design.md`: 変更内容の設計
- `tasklist.md`: タスクリスト

### ソースコード(`src/`)

- Xcode プロジェクト一式が配置される
- 例:
  ```
  src/
  ├── MyApp.xcodeproj/
  ├── MyApp/                  # App ターゲット (Swift / SwiftUI)
  ├── MyAppTests/             # ユニットテスト (XCTest)
  └── MyAppUITests/           # UIテスト (XCTest UI Testing)
  ```

## 開発プロセス

### 初回セットアップ

1. このテンプレートをクローン
2. Xcode で `src/` 配下に新規プロジェクトを作成（Interface: SwiftUI、Language: Swift、Tests: include）
3. `/setup-project` で永続的ドキュメント作成(対話的に6つ作成)
4. `/add-feature [機能]` で機能実装

### 日常的な使い方

**基本は普通に会話で依頼してください:**

```bash
# ドキュメントの編集
> PRDに新機能を追加してください
> architecture.mdのパフォーマンス要件を見直して
> glossary.mdに新しいドメイン用語を追加

# 機能追加(定型フローはコマンド)
> /add-feature ユーザープロフィール編集

# 詳細レビュー(詳細なレポートが必要なとき)
> /review-docs docs/product-requirements.md
```

**ポイント**: スペック駆動開発の詳細を意識する必要はありません。Claude Codeが適切なスキルを判断してロードします。

## ビルド・テスト・品質チェックの基本コマンド

実行は macOS + Xcode 環境で行います（Claude Code を macOS で起動するか、ホスト側のターミナルで実行してください）。

```bash
# Xcode プロジェクト名・スキーム名は実際のプロジェクトに合わせて差し替え
SCHEME="MyApp"
DESTINATION="platform=iOS Simulator,name=iPhone 15"

# ビルド
xcodebuild -project src/MyApp.xcodeproj -scheme "$SCHEME" -destination "$DESTINATION" build

# テスト
xcodebuild test -project src/MyApp.xcodeproj -scheme "$SCHEME" -destination "$DESTINATION"

# リント
swiftlint lint src/

# フォーマット (lint チェックのみ)
swift-format lint -r src/

# フォーマット (実ファイル修正)
swift-format format -i -r src/
```

> Swift Package のみのターゲットや SPM ベースのプロジェクトでは `swift build` / `swift test` も利用可能です。

## ドキュメント管理の原則

### 永続的ドキュメント(`docs/`)

- 基本設計を記述
- 頻繁に更新されない
- プロジェクト全体の「北極星」

### 作業単位のドキュメント(`.steering/`)

- 特定の作業に特化
- 作業ごとに新規作成
- 履歴として保持
