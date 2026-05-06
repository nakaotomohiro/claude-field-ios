# 用語集作成ガイド (iOS / Swift プロジェクト)

## 基本原則

### 1. 明確で一貫した定義

用語の定義は曖昧さを排除し、誰が読んでも同じ理解ができるようにします。

**悪い例**:
```markdown
## タスク
ユーザーがやるべきこと
```

**良い例**:
```markdown
## タスク (Task)
**定義**: ユーザーが完了すべき作業の単位。タイトル、説明、期限、
ステータス(未着手/進行中/完了)、優先度を持つ。

**関連用語**: サブタスク、タスクグループ、タスクステータス

**使用例**:
- 「タスクを追加する」: 新しいタスクをアプリに登録する
- 「タスクを完了する」: タスクのステータスを完了に変更する

**Swift 型**: `Task` (`src/MyApp/Core/Domain/Models/Task.swift`)
```

### 2. 具体例を含める

抽象的な定義だけでなく、具体的な使用例を示します。

**例**:
```markdown
## 優先度 (Priority)
**定義**: タスクの重要度と緊急度を示す3段階の指標

**Swift 型**:
```swift
enum TaskPriority: String, Codable, CaseIterable {
    case high, medium, low
}
```

**値の定義**:
- `high`: 緊急かつ重要。即座に対応が必要
- `medium`: 重要だが緊急ではない。計画的に対応
- `low`: 重要度・緊急度ともに低い。時間があれば対応

**判断基準**:
- high: 期限が24時間以内、または他のタスクをブロック
- medium: 期限が1週間以内
- low: 期限が1週間以上先、または期限なし

**使用例**:
```swift
let task = Task(title: "セキュリティ脆弱性の修正", priority: .high)
```
```

### 3. 関連用語をリンクする

用語同士の関係性を明確にします。

```markdown
## タスク (Task)
**定義**: [定義]

**関連用語**:
- [サブタスク](#サブタスク): タスクを細分化したもの
- [タスクグループ](#タスクグループ): 複数のタスクをまとめたもの
- [タスクステータス](#タスクステータス): タスクの進行状態
```

## 用語の分類方法

### ドメイン用語の定義

**対象**: プロジェクト固有のビジネス概念

**定義すべき項目**:
```markdown
## [用語]

**定義**: [1-2文での簡潔な定義]

**説明**: [詳細な説明、背景、制約]

**関連用語**: [関連する他の用語]

**使用例**: [具体的な使用シーン]

**Swift 型**: [該当する Swift 型と配置先]

**英語表記**: [English term] (グローバル展開がある場合)
```

**例**:
```markdown
## ステアリングファイル (Steering File)

**定義**: 短期的なタスク管理のために作成される一時的なドキュメント

**説明**:
ステアリングファイルは `.steering/[YYYYMMDD]-[task-name]/` ディレクトリに
配置され、タスク完了後に削除またはアーカイブされます。タスクの仕様、
実装メモ、レビュー記録などを含みます。

**関連用語**:
- [永続ドキュメント](#永続ドキュメント): 長期保存される `docs/` 配下の設計ドキュメント
- [タスクモード](#タスクモード): ステアリングファイルを使用する開発モード

**使用例**:
- 「機能追加のためにステアリングファイルを作成する」
- 「タスク完了後、ステアリングファイルを削除またはアーカイブする」

**ディレクトリ構造**:
```
.steering/
└── 20260101-add-priority-feature/
    ├── requirements.md
    ├── design.md
    └── tasklist.md
```

**英語表記**: Steering File
```

### 技術用語の定義

**対象**: 使用している技術、フレームワーク、ツール

```markdown
## [技術名]

**定義**: [技術の簡潔な説明]

**公式サイト**: [URL]

**本プロジェクトでの用途**: [どのように使用しているか]

**バージョン**: [使用バージョン]

**選定理由**: [なぜこの技術を選んだか]

**代替技術**: [検討した他の選択肢]

**関連ドキュメント**: [内部ドキュメントへのリンク]

**設定ファイル**: [設定ファイルのパス]
```

**例**:
```markdown
## SwiftUI

**定義**: Apple が提供する宣言的 UI フレームワーク

**公式サイト**: https://developer.apple.com/xcode/swiftui/

**本プロジェクトでの用途**:
全画面を SwiftUI で実装。状態と UI のバインディングにより、
状態管理と再描画の整合性を最小コードで実現する。
UIKit 連携が必要な箇所のみ `UIViewRepresentable` で橋渡しする。

**バージョン**: iOS 16+ 対応

**選定理由**:
- Preview による高速な反復開発
- 状態に応じた自動再描画
- ダークモード / Dynamic Type 対応が容易

**代替技術**:
- UIKit: 細かい制御は強いが、コード量が増えやすい
- React Native / Flutter: クロスプラットフォーム対応の代わりに
  ネイティブ機能の追従が遅れる

**関連ドキュメント**:
- [アーキテクチャ設計書](./architecture.md#技術スタック)
- [開発ガイドライン](./development-guidelines.md#SwiftUI-の書き方)
```

### 略語・頭字語の定義

**原則**:
- 正式名称を明記
- 初出時は略語と正式名称を併記
- プロジェクト固有の略語は避ける

**例**:
```markdown
## MVVM

**正式名称**: Model-View-ViewModel

**意味**: View の状態管理を ViewModel が担う UI アーキテクチャパターン

**本プロジェクトでの適用**:
View(SwiftUI)が ViewModel を `@StateObject` で保持し、ユーザー操作を ViewModel
のメソッドへ委譲、ViewModel が `@Published` プロパティを更新することで View が
再描画される。

**実装**: `src/MyApp/Features/` 配下

**関連用語**:
- [Service / UseCase](#service): ビジネスロジックの実装層
- [Repository](#repository): データソース抽象化層

## TDD

**正式名称**: Test-Driven Development

**意味**: テストを先に書いてから実装を行う開発手法

**本プロジェクトでの適用**:
ロジック層(Service / Repository / ドメインモデル)で TDD を採用。

**手順**:
1. テストを書く
2. テストを実行 → 失敗を確認
3. 実装を書く
4. テストを実行 → 成功を確認
5. リファクタリング

**参考**: [開発ガイドライン](./development-guidelines.md#テスト戦略)
```

### アーキテクチャ用語の定義

**対象**: システム設計・パターンに関する概念

**例**:
```markdown
## レイヤードアーキテクチャ (Layered Architecture)

**定義**: システムを役割ごとに複数の層に分割し、上位層から下位層への
一方向の依存関係を持たせる設計パターン

**本プロジェクトでの適用**:

```
View (SwiftUI)
    ↓
ViewModel
    ↓
Service / UseCase
    ↓
Repository
    ↓
Data Source (Local / Remote)
```

**各層の責務**:
- **View**: 状態の表示、ユーザー入力の受付
- **ViewModel**: View の状態保持、ユースケース呼び出し
- **Service / UseCase**: ビジネスロジック
- **Repository**: データの抽象化
- **Data Source**: 実際の入出力(API / SwiftData / Keychain)

**メリット**:
- 関心の分離による保守性向上
- 各層を独立してテスト可能
- 変更の影響範囲が限定的

**デメリット**:
- 小規模アプリでは過剰になる可能性
- 層間のデータ変換のオーバーヘッド

**依存関係のルール**:
- ✅ View → ViewModel
- ✅ ViewModel → Service
- ✅ Service → Repository
- ❌ Repository → Service
- ❌ Service → ViewModel

**実装箇所**: `src/MyApp/` のディレクトリ構造に反映

**参考資料**:
- [アーキテクチャ設計書](./architecture.md)
- [リポジトリ構造定義書](./repository-structure.md)
```

## 状態遷移の定義

**例**:
```markdown
## タスクステータス (Task Status)

**定義**: タスクの進行状態を示す列挙型

**Swift 型**:
```swift
enum TaskStatus: String, Codable, CaseIterable {
    case todo
    case inProgress
    case completed
}
```

**取りうる値**:

| ステータス | 意味 | 遷移条件 | 次の状態 |
|----------|------|---------|---------|
| `todo` | 未着手 | タスク作成時の初期状態 | `inProgress` |
| `inProgress` | 進行中 | ユーザーがタスクを開始 | `completed` / `todo` |
| `completed` | 完了 | ユーザーがタスクを完了 | `todo`(再オープン) |

**状態遷移図**:
```mermaid
stateDiagram-v2
    [*] --> todo: タスク作成
    todo --> inProgress: 作業開始
    inProgress --> completed: 完了
    inProgress --> todo: 中断
    completed --> todo: 再オープン
    completed --> [*]: アーカイブ
```

**実装**:
```swift
struct TaskStatusTransition {
    static func canTransition(from: TaskStatus, to: TaskStatus) -> Bool {
        switch (from, to) {
        case (.todo, .inProgress),
             (.inProgress, .completed),
             (.inProgress, .todo),
             (.completed, .todo):
            return true
        default:
            return false
        }
    }
}
```
```

## エラー・例外の定義

**例**:
```markdown
## ValidationError

**型名**: `ValidationError`

**準拠**: `Error`, `LocalizedError`

**発生条件**:
ユーザー入力がビジネスルールに違反した場合に発生します。

**対処方法**:
- ユーザー: エラーメッセージに従って入力を修正
- 開発者: バリデーションロジックが正しいか確認

**ログレベル**: warn(ユーザー起因のため)

**実装箇所**: `src/MyApp/Core/Domain/Errors/ValidationError.swift`

**使用例**:
```swift
struct ValidationError: LocalizedError {
    let field: String
    let message: String

    var errorDescription: String? { message }
}

// スロー
guard !title.isEmpty else {
    throw ValidationError(field: "title", message: "タイトルは必須です")
}

// ハンドリング
do {
    try await service.create(data)
} catch let error as ValidationError {
    // フィールド名と一緒に UI 上に表示
    self.errors[error.field] = error.message
}
```
```

## iOS / Apple プラットフォーム特有の用語

iOS 開発で頻出する用語のうち、プロジェクト固有の方針に関わるものを掲載します。

例:
- **TestFlight**: ベータ配信プラットフォーム。社内検証で利用。
- **App Privacy / Nutrition Label**: App Store Connect で開示するプライバシー情報。本プロジェクトでは「収集データなし」想定。
- **ATS (App Transport Security)**: HTTPS を強制する仕組み。本プロジェクトでは例外を許可しない。
- **Universal App**: iPhone / iPad 双方で動作するアプリ。本プロジェクトでは [iPhone のみ / Universal] とする。

## 用語の保守・更新

### 用語追加のタイミング

**追加すべき時**:
- 新しい概念が導入された
- チームメンバーから質問があった用語
- ドキュメントで 3 回以上出現する用語
- 外部 SDK / API を統合した時

**追加不要な時**:
- プログラミング一般の用語(変数、関数など)
- 一度しか使わない一時的な用語

### 更新のワークフロー

1. **用語の追加・変更**: 適切なカテゴリに追加し、定義項目をすべて埋める
2. **レビュー**: チームメンバーに共有、定義の妥当性を確認
3. **影響範囲の確認**: 用語を使用している箇所を検索し、必要に応じて他ドキュメントを更新

### 索引の管理

**五十音順・アルファベット順に整理**:

```markdown
## 索引

### あ行
- [アクセシビリティ](#アクセシビリティ) - iOS 用語
- [エラーハンドリング](#エラーハンドリング) - 技術用語

### か行
- [カバレッジ](#カバレッジ) - 技術用語

### さ行
- [ステアリングファイル](#ステアリングファイル) - ドメイン用語

### た行
- [タスク](#タスク) - ドメイン用語
- [TDD](#TDD) - 略語

### A-Z
- [MVVM](#MVVM) - 略語
- [SwiftUI](#SwiftUI) - 技術用語
- [TestFlight](#TestFlight) - iOS 用語
```

## チェックリスト

- [ ] 全ての用語が明確に定義されている
- [ ] Swift 型で表現される概念は型名と配置パスを明記している
- [ ] 具体例が含まれている
- [ ] 関連用語がリンクされている
- [ ] カテゴリが適切に分類されている
- [ ] 技術用語にバージョン情報がある
- [ ] 略語に正式名称が記載されている
- [ ] 状態遷移が図解されている
- [ ] エラーに対処方法が記載されている
- [ ] 索引が整理されている
- [ ] 変更履歴が記録されている
