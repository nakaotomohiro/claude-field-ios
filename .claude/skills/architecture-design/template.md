# 技術仕様書 (Architecture Design Document)

## 対応プラットフォーム

| 項目 | 内容 |
|------|------|
| 対応OS | iOS [最低バージョン]+ |
| 対応デバイス | iPhone / iPad / [必要なら Apple Watch / Vision Pro] |
| 画面向き | Portrait / Landscape |
| ダークモード | 対応 / 非対応 |
| ローカライゼーション | [対応言語] |

## テクノロジースタック

### 言語・ランタイム

| 技術 | バージョン |
|------|-----------|
| Swift | [version] |
| Xcode | [version] |
| 最低 iOS デプロイメントターゲット | [version] |

### UI / フレームワーク

| 技術 | バージョン | 用途 | 選定理由 |
|------|-----------|------|----------|
| SwiftUI | iOS [N]+ | UI 構築 | [理由] |
| UIKit | (必要に応じて) | [用途] | [理由] |
| Combine / async-await | iOS [N]+ | 非同期・イベント処理 | [理由] |

### 主要ライブラリ (Swift Package Manager)

| ライブラリ | バージョン | 用途 | 選定理由 |
|-----------|-----------|------|----------|
| [名称] | [version] | [用途] | [理由] |
| [名称] | [version] | [用途] | [理由] |

### 開発ツール

| 技術 | バージョン | 用途 | 選定理由 |
|------|-----------|------|----------|
| SwiftLint | [version] | リント | [理由] |
| swift-format | [version] | フォーマット | [理由] |
| Fastlane | [version] | (任意) ビルド・配信自動化 | [理由] |

## アーキテクチャパターン

### 採用パターン: [MVVM / Clean Architecture / TCA / VIPER ...]

```
┌─────────────────────────────────────────────┐
│  View (SwiftUI)                             │ ← ユーザー入力、状態の表示
├─────────────────────────────────────────────┤
│  ViewModel (`@Observable` / ObservableObject)│ ← View の状態を保持、ユースケース呼び出し
├─────────────────────────────────────────────┤
│  Service / UseCase                          │ ← ビジネスロジック
├─────────────────────────────────────────────┤
│  Repository                                 │ ← データの抽象化
├─────────────────────────────────────────────┤
│  Data Source (Local / Remote)               │ ← 永続化、API
└─────────────────────────────────────────────┘
```

#### View
- **責務**: 状態の表示、ユーザー入力の受付
- **許可**: ViewModel への参照
- **禁止**: Service / Repository への直接アクセス、ビジネスロジック

#### ViewModel
- **責務**: View の状態保持、ユースケース呼び出し、結果の整形
- **許可**: Service の呼び出し
- **禁止**: SwiftUI / UIKit への依存(`View`/`UIKit` を import しない)

#### Service / UseCase
- **責務**: ビジネスロジック、複数 Repository の調整
- **許可**: Repository の呼び出し
- **禁止**: View / ViewModel への依存

#### Repository
- **責務**: データの取得・保存(API / DB / ファイル)
- **許可**: Data Source の呼び出し
- **禁止**: ビジネスロジックの実装

## モジュール分割戦略

| モジュール | 役割 | 公開 API |
|-----------|------|----------|
| App | エントリポイント、DI、Routing | `@main App` |
| Features/[X] | 機能単位の View / ViewModel | View 型のみ |
| Core/Domain | エンティティ、ユースケース、プロトコル | プロトコル中心 |
| Core/Data | Repository 実装、API クライアント、DB | プロトコル経由 |
| Core/UI | 共通 UI コンポーネント | View 型 |

> 規模に応じて Swift Package で物理分割するかを判断します(分割すると依存方向を強制でき、ビルド単位を縮められる利点がある一方、初期コストが増えます)。

## データ永続化戦略

### ストレージ方式

| データ種別 | ストレージ | フォーマット | 理由 |
|-----------|----------|-------------|------|
| 構造化データ(関連あり) | SwiftData / Core Data | DB | クエリ・マイグレーションが容易 |
| 単純な設定値 | UserDefaults | KV | 軽量 |
| 機密情報(トークン等) | Keychain | KV | セキュア |
| 大きなファイル | FileManager (Documents/Caches) | バイナリ | サイズ管理が必要 |

### マイグレーション戦略

- スキーマ変更時の方針(SwiftData の `Schema` 移行、Core Data の Lightweight Migration など)
- バージョン番号管理: `UserDefaults` に `schemaVersion` を持つ など

### バックアップ戦略
- iCloud バックアップ対象に含める/外す方針
- 重要データは `Documents/`、再生成可能なキャッシュは `Caches/` に配置

## ネットワーク層

- 基本: `URLSession` + `async/await`
- 認証: [Bearer / OAuth / Sign in with Apple]
- 共通エラーハンドリング: HTTP ステータス → ドメインエラーへの変換層を用意
- リトライ・タイムアウト: [方針]
- ATS: 例外を作らない(`NSAllowsArbitraryLoads = NO`)

## パフォーマンス要件

### 起動・遷移

| 操作 | 目標時間 | 測定環境 |
|------|---------|---------|
| コールドスタート | 2 秒以内 | iPhone 12 / iOS 17 |
| 主要画面表示 | API 取得後 200ms 以内 | 同上 |

### リソース使用量

| リソース | 上限 | 理由 |
|---------|------|------|
| メモリ | [MB] | バックグラウンドキル回避 |
| CPU | [%] | バッテリー影響 |
| 通信量 | [MB/日] | データ通信プラン考慮 |

## セキュリティ

### データ保護

- 機密情報: Keychain に保存
- 通信: TLS 1.2 以上、ATS 例外なし
- 入力検証: バリデーションは Service 層に集約
- ログ: 機密情報を出力しない

### App Privacy

- 収集するデータ種別を明示(App Store Connect の Nutrition Label)
- `Info.plist` に必要な利用目的(`NSCameraUsageDescription` など)を明記

### 認証・認可

- 認証フロー: [Sign in with Apple / OAuth など]
- セッション失効時の挙動: ログイン画面へ自動遷移

## アクセシビリティ要件

- VoiceOver: 全インタラクティブ要素にラベル
- Dynamic Type: 最大サイズでもレイアウト崩れがないこと
- カラーコントラスト: WCAG AA
- ダークモード: 全画面対応

## ローカライゼーション要件

- 対応言語: [言語リスト]
- 文字列管理: `String Catalog` (`*.xcstrings`) または `Localizable.strings`
- 日付・通貨: `Foundation` のロケール対応 API を使用

## スケーラビリティ設計

### データ増加への対応

- 想定データ量: [例: 10,000 件のローカルレコード]
- ページネーション: [方針]
- アーカイブ戦略: [方針]

### 機能拡張性

- Feature 追加時のディレクトリパターン
- 設定のカスタマイズ範囲

## テスト戦略

### ユニットテスト (XCTest)
- 対象: ViewModel / Service / Repository / ドメインロジック
- カバレッジ目標: 80%(ロジック層)

### スナップショットテスト(任意)
- 主要 SwiftUI コンポーネント

### UI テスト (XCTest UI Testing)
- 主要なユーザーシナリオを E2E で

### 手動検証
- TestFlight 配信での社内検証
- アクセシビリティ検証(VoiceOver / Dynamic Type 最大)

## ビルド・配信

| 項目 | 内容 |
|------|------|
| バンドル ID | `com.example.<app>` |
| ビルド構成 | Debug / Release / (Staging) |
| 署名 | Automatic Signing / Manual |
| 配信 | TestFlight → App Store |
| バージョニング | `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` の運用方針 |

## CI / CD(該当する場合)

- 利用サービス: [GitHub Actions(macOS runner) / Xcode Cloud / Bitrise など]
- ジョブ:
  - Lint (`swiftlint`)
  - Format check (`swift-format lint`)
  - Build (`xcodebuild build`)
  - Test (`xcodebuild test`)
  - 配信 (TestFlight など)

## 技術的制約

- Xcode の最低バージョン: [version]
- iOS の最低デプロイメントターゲット: [version]
- 第三者 SDK の制約: [必要に応じて]

## 依存関係管理

| ライブラリ | 用途 | バージョン管理方針 |
|-----------|------|-------------------|
| [名称] | [用途] | `from: "x.y.z"` / `exact: "x.y.z"` |
| [名称] | [用途] | [固定/範囲指定] |
