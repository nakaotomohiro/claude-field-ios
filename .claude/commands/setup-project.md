---
description: 初回セットアップ: 6つの永続ドキュメントを対話的に作成する (iOS / Swift / SwiftUI 想定)
---

# 初回プロジェクトセットアップ

このコマンドは、iOS アプリ開発プロジェクトの6つの永続ドキュメントを対話的に作成します。

## 実行方法

```bash
claude
> /setup-project
```

## 前提条件

- Xcode で `src/` 配下にプロジェクトが作成済み（または作成予定）であること
  - 例: `src/MyApp.xcodeproj`、`src/MyApp/`、`src/MyAppTests/`
- 言語は Swift、UI は SwiftUI を想定（必要に応じて UIKit 併用）

## 実行前の確認

`docs/ideas/` ディレクトリ内のファイルを確認します。
```bash
# 確認
ls docs/ideas/

# ファイルが存在する場合
✅ docs/ideas/initial-requirements.md が見つかりました
   この内容を元にPRDを作成します

# ファイルが存在しない場合
⚠️  docs/ideas/ にファイルがありません
   対話形式でPRDを作成します
```

`src/` ディレクトリ内も確認し、Xcode プロジェクトの構成を把握します。

```bash
ls src/
```

## 手順

### ステップ0: インプットの読み込み

1. `docs/ideas/` 内のマークダウンファイルを全て読む
2. `src/` 内の Xcode プロジェクト名・既存コード（あれば）を確認
3. 内容を理解し、PRD作成の参考にする

### ステップ1: プロダクト要求定義書の作成

1. **prd-writingスキル**をロード
2. `docs/ideas/`の内容を元に`docs/product-requirements.md`を作成
3. 壁打ちで出たアイデアを具体化:
   - 詳細なユーザーストーリー
   - 受け入れ条件
   - 非機能要件（iOS 最低サポートバージョン、対応デバイス、起動時間、消費電力など）
   - 成功指標
4. ユーザーに確認を求め、**承認されるまで待機**

**以降のステップはプロダクト要求定義書の内容を元にするため、自動的に作成する**

### ステップ2: 機能設計書の作成

1. **functional-designスキル**をロード
2. `docs/product-requirements.md`を読む
3. スキルのテンプレートとガイドに従って`docs/functional-design.md`を作成
   - 画面遷移図（SwiftUI の `NavigationStack` / `TabView` 想定）
   - データモデル（Swift の `struct` / `enum` で表現）
   - View / ViewModel / Service / Repository の責務分割
   - ユースケース（シーケンス図）

### ステップ3: アーキテクチャ設計書の作成

1. **architecture-designスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートとガイドに従って`docs/architecture.md`を作成
   - 採用する設計パターン（MVVM / Clean Architecture / TCA など）
   - 技術スタック（Swift, SwiftUI, Combine, async/await など）
   - 依存ライブラリ（SPM 経由）
   - データ永続化（Core Data / SwiftData / UserDefaults / Keychain など）
   - ネットワーク層（URLSession / async-await / 認証）

### ステップ4: リポジトリ構造定義書の作成

1. **repository-structureスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートに従って`docs/repository-structure.md`を作成
   - Xcode プロジェクト前提のディレクトリ構造
   - グループ／フォルダの分け方（Features / Core / UI / Resources など）
   - テストターゲットの構造

### ステップ5: 開発ガイドラインの作成

1. **development-guidelinesスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートに従って`docs/development-guidelines.md`を作成
   - Swift コーディング規約（命名・型・エラーハンドリング・並行処理）
   - SwiftLint / swift-format の設定方針
   - Git 運用ルール
   - テスト戦略（XCTest / XCTest UI Testing / カバレッジ目標）

### ステップ6: 用語集の作成

1. **glossary-creationスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートに従って`docs/glossary.md`を作成

## 完了条件

- 6つの永続ドキュメントが全て作成されていること

完了時のメッセージ:
```
「初回セットアップが完了しました!

作成したドキュメント:
✅ docs/product-requirements.md
✅ docs/functional-design.md
✅ docs/architecture.md
✅ docs/repository-structure.md
✅ docs/development-guidelines.md
✅ docs/glossary.md

これで iOS アプリ開発を開始する準備が整いました。

今後の使い方:
- ドキュメントの編集: 普通に会話で依頼してください
  例: 「PRDに新機能を追加して」「architecture.mdを見直して」

- 機能の追加: /add-feature [機能名] を実行してください
  例: /add-feature ユーザー認証

- ドキュメントレビュー: /review-docs [パス] を実行してください
  例: /review-docs docs/product-requirements.md
」
```
