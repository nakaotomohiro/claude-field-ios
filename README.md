# iOS 開発用 スペック駆動開発テンプレート

Claude Code と連携した **iOS アプリ開発のためのスペック駆動開発スターターテンプレート**です。
ドキュメントを整備しながら機能を実装していく開発フローが組み込まれています。

---

## このテンプレートについて

### スペック駆動開発とは

「何を作るか」を定義した**永続ドキュメント**（`docs/`）と、「今回何をするか」を定義した**ステアリングファイル**（`.steering/`）の2層構造で開発を管理するアプローチです。

```
docs/                        ← プロジェクト全体の「北極星」（頻繁に更新されない）
  product-requirements.md    ← プロダクト要求定義書
  functional-design.md       ← 機能設計書
  architecture.md            ← 技術仕様書
  repository-structure.md    ← リポジトリ構造定義書
  development-guidelines.md  ← 開発ガイドライン
  glossary.md                ← ユビキタス言語定義
  ideas/                     ← 壁打ち・ブレインストーミングの成果物

.steering/                   ← 作業単位のドキュメント（作業ごとに新規作成）
  YYYYMMDD-[タスク名]/
    requirements.md          ← 今回の作業の要求内容
    design.md                ← 実装アプローチ
    tasklist.md              ← 具体的なタスクリスト（進捗管理）

src/                         ← Xcode プロジェクト一式を配置
  MyApp.xcodeproj/
  MyApp/                     ← App ターゲット (Swift / SwiftUI)
  MyAppTests/                ← ユニットテスト (XCTest)
  MyAppUITests/              ← UI テスト (XCTest UI Testing)
```

### 基本的な開発フロー

```
1. ドキュメント作成  →  2. 作業計画  →  3. 実装  →  4. 検証  →  5. ドキュメント更新
     (docs/)              (.steering/)    (src/)         (Xcode/CI)
```

---

## 技術スタック

| 項目 | 内容 |
|------|------|
| 開発環境 | macOS + Xcode 15+ |
| 言語 | Swift 5.x |
| UI | SwiftUI（必要に応じて UIKit 併用） |
| 最低サポートOS | iOS 16+ ※プロジェクトで決定 |
| パッケージ管理 | Swift Package Manager (SPM) |
| テスト | XCTest（XCTest UI Testing も含む） |
| リント | SwiftLint |
| フォーマッタ | swift-format（または SwiftFormat） |
| 設計パターン | MVVM（デフォルト）／状況に応じて Clean Architecture / TCA |

> iOS のビルド・テストは **macOS + Xcode が必須**です。Linux / WSL 環境ではビルドできません。

---

## セットアップ

### 1. このテンプレートを新しいリポジトリとして使う

**1-1. テンプレートをクローン**

```bash
git clone <このリポジトリの URL> my-ios-app
cd my-ios-app
```

**1-2. GitHub に新しいリポジトリを作成して push**

```bash
git remote remove origin
gh auth login   # 未認証の場合
gh repo create <your-username>/my-ios-app --private --source=. --remote=origin
git branch -M main
git push -u origin main
```

### 2. Xcode で `src/` 配下にプロジェクトを作成

1. Xcode を起動 → **Create New Project**
2. テンプレートで **iOS → App** を選択
3. 設定:
   - **Interface**: SwiftUI
   - **Language**: Swift
   - **Include Tests**: ON
4. 保存先として **このリポジトリの `src/`** を選択
5. プロジェクトが `src/<アプリ名>.xcodeproj` として配置されることを確認

### 3. 推奨ツールのインストール（macOS）

```bash
# SwiftLint
brew install swiftlint

# swift-format
brew install swift-format
```

### 4. Claude Code を起動

```bash
cd my-ios-app
claude
```

---

## 開発手順

### 初回セットアップ: `/setup-project`

プロジェクト開始時に一度だけ実行します。Claude との対話形式で `docs/` 配下の6つの永続ドキュメントを作成します。

```
> /setup-project
```

事前に `docs/ideas/` にアイデアや要件メモを置いておくと、それを元に各ドキュメントを生成します。

**作成されるドキュメント:**

1. `docs/product-requirements.md` — プロダクト要求定義書
2. `docs/functional-design.md` — 機能設計書（画面遷移・データモデル・ViewModel 設計など）
3. `docs/architecture.md` — 技術仕様書（Swift / SwiftUI / 採用ライブラリ / アーキテクチャパターン）
4. `docs/repository-structure.md` — リポジトリ構造定義書（Xcode プロジェクト前提のディレクトリ構成）
5. `docs/development-guidelines.md` — 開発ガイドライン（Swift コーディング規約 / Git 運用 / テスト方針）
6. `docs/glossary.md` — ユビキタス言語定義

### 機能追加: `/add-feature [機能名]`

新機能を実装するときに使います。ステアリングファイルの作成から実装・検証・振り返りまでを自動で実行します。

```
> /add-feature ユーザー認証
> /add-feature 商品一覧画面
```

**自動実行される流れ:**

1. `.steering/YYYYMMDD-[機能名]/` を作成
2. 永続ドキュメントと既存コード（`src/` 配下）を調査
3. `requirements.md`, `design.md`, `tasklist.md` を生成
4. `tasklist.md` の全タスクを順番に実装
5. `implementation-validator` サブエージェントで品質検証
6. `xcodebuild test` / `swiftlint` / `swift-format lint` を実行
7. 振り返りを `tasklist.md` に記録

### 日常的な使い方

基本は普通の会話で依頼します。

```
> PRDに新機能を追加してください
> architecture.mdのパフォーマンス要件を見直して
> glossary.mdに新しいドメイン用語を追加
```

---

## ビルド・テスト・品質チェックの基本コマンド

> プロジェクト名・スキーム名は実際の値に差し替えてください。

```bash
SCHEME="MyApp"
PROJECT="src/MyApp.xcodeproj"
DESTINATION="platform=iOS Simulator,name=iPhone 15"

# ビルド
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION" build

# テスト
xcodebuild test -project "$PROJECT" -scheme "$SCHEME" -destination "$DESTINATION"

# リント
swiftlint lint src/

# フォーマットチェック
swift-format lint -r src/

# フォーマット適用
swift-format format -i -r src/
```

---

## Claude Code カスタマイズ構成

`.claude/` 配下にプロジェクト固有の設定が含まれています。

### スラッシュコマンド（`.claude/commands/`）

Claude との会話で `/コマンド名` として呼び出せる定義済みワークフローです。

| コマンド | 説明 |
|----------|------|
| `/setup-project` | 初回セットアップ。`docs/ideas/` の内容を元に6つの永続ドキュメントを対話的に作成する |
| `/add-feature [機能名]` | 新機能の追加。計画・実装・検証・振り返りまでを完全自動で実行する |
| `/review-docs [パス]` | 指定したドキュメントを `doc-reviewer` サブエージェントで詳細レビューする |

### スキル（`.claude/skills/`）

コマンドや Claude が内部で呼び出す、特定用途のガイドとテンプレートのセットです。

| スキル | 説明 |
|--------|------|
| `steering` | `.steering/` ファイルの作成・進捗管理・振り返り記録を担う中核スキル |
| `prd-writing` | プロダクト要求定義書（PRD）の作成ガイドとテンプレート |
| `functional-design` | 機能設計書の作成ガイドとテンプレート |
| `architecture-design` | アーキテクチャ設計書の作成ガイドとテンプレート（Swift / SwiftUI 想定） |
| `repository-structure` | Xcode プロジェクトを前提としたリポジトリ構造定義書のガイド |
| `development-guidelines` | Swift / iOS 向け開発ガイドラインのガイドとテンプレート |
| `glossary-creation` | ユビキタス言語定義（用語集）の作成ガイドとテンプレート |

### サブエージェント（`.claude/agents/`）

特定のタスクに特化した独立動作のエージェント定義です。メインの会話コンテキストを消費せずに並列実行できます。

| エージェント | 説明 |
|--------------|------|
| `doc-reviewer` | ドキュメントの品質を「完全性・明確性・一貫性・実装可能性・測定可能性」の5観点で評価し、改善提案をレポート出力する |
| `implementation-validator` | 実装コード(Swift)をスペックとの整合性・コード品質・テストカバレッジ・セキュリティ・パフォーマンスの観点で検証し、結果をレポート出力する |

### その他の設定ファイル

| ファイル | 説明 |
|----------|------|
| `CLAUDE.md` | プロジェクトメモリ。Claude が会話のたびに読み込む指示書 |
| `.claude/settings.json` | Claude Code のパーミッション設定 |
