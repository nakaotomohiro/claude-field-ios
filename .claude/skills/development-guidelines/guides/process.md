# プロセスガイド (Process Guide / iOS / Swift)

## 基本原則

### 1. 具体例を豊富に含める

抽象的なルールだけでなく、具体的なコード例を提示します。

**悪い例**:
```
変数名は分かりやすくすること
```

**良い例**:
```swift
// ✅ 良い例: 役割が明確
let userAuthenticationService = UserAuthenticationService()
let taskRepository = TaskRepository()

// ❌ 悪い例: 曖昧
let auth = Service()
let repo = Repository()
```

### 2. 理由を説明する

「なぜそうするのか」を明確にします。

**例**:
```
## エラーを `try?` で握り潰さない

理由: try? でエラーを無視すると、失敗時の原因究明が困難になります。
予期されるエラーは適切な `LocalizedError` 型で表現し、UI に意味のあるメッセージを
出すか、上位に再 throw して呼び出し元が判断できるようにします。
```

### 3. 測定可能な基準を設定

曖昧な表現を避け、具体的な数値を示します。

**悪い例**:
```
コードカバレッジは高く保つこと
```

**良い例**:
```
コードカバレッジ目標:
- ロジック層 (ViewModel / Service / Repository): 80% 以上
- ドメインモデル: 90% 以上
- UI 層: 主要シナリオを XCUITest で 1 本以上
```

## Git 運用ルール

### ブランチ戦略 (Git Flow ベース)

```
main (本番 / TestFlight)
└── develop (開発統合)
    ├── feature/* (新機能)
    ├── fix/* (バグ修正)
    └── release/* (リリース準備、必要に応じて)
```

**運用ルール**:
- **main**: TestFlight / App Store にリリース可能な状態
- **develop**: 次期リリースに向けた最新の開発コードを統合
- **feature/\*、fix/\***: develop から分岐し、PR で develop へマージ
- **直接コミット禁止**: すべてのブランチで PR レビューを必須
- **マージ方針**: feature → develop は squash、develop → main は merge commit

### コミットメッセージの規約 (Conventional Commits)

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Type**:
```
feat:     新機能 (minor)
fix:      バグ修正 (patch)
docs:     ドキュメント
style:    フォーマット
refactor: リファクタリング
perf:     パフォーマンス改善
test:     テスト追加・修正
build:    ビルドシステム / Xcode プロジェクト変更
ci:       CI/CD 設定
chore:    依存更新など
BREAKING CHANGE: 破壊的変更 (major)
```

**良い例**:
```
feat(task): 優先度設定機能を追加

ユーザーがタスクに優先度を設定できるようにしました。

実装内容:
- Task に priority プロパティを追加
- TaskRow に優先度バッジを表示
- 優先度フィルタを実装

Closes #123
```

### プルリクエストのテンプレート

```markdown
## 変更の種類
- [ ] 新機能 (feat)
- [ ] バグ修正 (fix)
- [ ] リファクタリング (refactor)
- [ ] ドキュメント (docs)
- [ ] その他 (chore / build / ci)

## 変更内容
### 何を変更したか
[簡潔な説明]

### なぜ変更したか
[背景・理由]

### どのように変更したか
- [変更点1]
- [変更点2]

## 動作確認
- [ ] iPhone 15 / iOS 17 シミュレータ
- [ ] iPhone SE (3rd) / iOS 16 シミュレータ
- [ ] 実機(該当する場合): [機種・iOS バージョン]
- [ ] ダークモード
- [ ] VoiceOver / Dynamic Type 最大(該当する場合)

## スクリーンショット / 画面録画
[該当する場合]

## 関連 Issue
Closes #[番号]
```

## テスト戦略

### テストピラミッド

```
       /\
      /UI\         少 (遅い、高コスト)
     /----\
    /統合 \         中
   /--------\
  /ユニット   \   多 (速い、低コスト)
 /------------\
```

**目標比率**:
- ユニットテスト (XCTest): 70%
- 統合テスト: 20%
- UI テスト (XCUITest): 10%

### テストの書き方

**Given-When-Then パターン**:

```swift
final class TaskServiceTests: XCTestCase {
    func test_create_validData_returnsTask() async throws {
        // Given
        let repo = TaskRepositoryMock()
        let service = TaskService(repository: repo)

        // When
        let task = try await service.create(.init(title: "テスト"))

        // Then
        XCTAssertEqual(task.title, "テスト")
    }
}
```

### カバレッジ目標

**測定方法**: Xcode Scheme の Test → Options → "Gather coverage for: All Targets" を有効化

```
- ロジック層 (ViewModel / Service / Repository): 80% 以上
- ドメインモデル / バリデーション: 90% 以上
- View 層: 主要シナリオを XCUITest で 1 本以上
```

> 100% を目指さない(コストと効果のバランス)。重要なビジネスロジックを優先します。

## コードレビュープロセス

### レビューの目的

1. **品質保証**: バグの早期発見
2. **知識共有**: チーム全体でコードベースを理解
3. **学習機会**: ベストプラクティスの共有

### 効果的なレビューのポイント

**レビュアー向け**:

1. **建設的なフィードバック**

```markdown
## ❌ 悪い例
このコードはダメです。

## ✅ 良い例
この処理だと O(n²) になっています。
`Set` を使えば O(n) に改善できます:

```swift
let knownIds = Set(currentTasks.map { $0.id })
let newOnly = incoming.filter { !knownIds.contains($0.id) }
```
```

2. **優先度の明示**

```markdown
[必須] セキュリティ: アクセストークンが UserDefaults に保存されています。Keychain に変更してください
[推奨] パフォーマンス: メインスレッドで JSON デコードしています。`Task.detached` で逃がしてはどうでしょうか
[提案] 可読性: この関数名をもっと意図が伝わる名前にできませんか?
[質問] この強制アンラップが安全な理由を教えてください
```

3. **ポジティブなフィードバックも**

```markdown
✨ ViewModel の境界が綺麗で、テストが書きやすそうです
👍 アクセシビリティラベルがちゃんと付いています
💡 この `@Observable` の使い方は他の Feature でも参考にしたいです
```

**レビュイー向け**:

1. **セルフレビュー**: PR 作成前に自分で Files changed を読み返す
2. **小さな PR**: 1 PR = 1 機能 / 変更行数 300 行以内推奨
3. **説明を丁寧に**: 採用した実装方針と検討した代替案を明記する

### レビュー時間の目安

- 小規模 PR (100 行以下): 15 分
- 中規模 PR (100-300 行): 30 分
- 大規模 PR (300 行以上): 1 時間以上 → **可能なら分割**

## 自動化の推進

### 品質チェックの自動化

**自動化項目と採用ツール**:

1. **Lint**: SwiftLint
   - 設定ファイル: `.swiftlint.yml`
   - 不要な警告は `disabled_rules` で個別に外す
2. **Format**: swift-format
   - 設定ファイル: `.swift-format`
3. **ビルド・テスト**: `xcodebuild`
4. **配信**: Fastlane / Xcode Cloud(任意)

**実装方法**:

#### 1. Pre-commit フック(任意)

`.git/hooks/pre-commit`(または `lefthook` などの管理ツール) で以下を実行:

```bash
#!/bin/sh
set -e
swiftlint lint --strict
swift-format lint -r src/
```

#### 2. CI/CD (例: GitHub Actions の macOS runner)

```yaml
# .github/workflows/ci.yml
name: CI
on:
  push:
    branches: [main, develop]
  pull_request:

jobs:
  build-and-test:
    runs-on: macos-14
    steps:
      - uses: actions/checkout@v4

      - name: Select Xcode
        run: sudo xcode-select -s /Applications/Xcode_15.4.app

      - name: Install tools
        run: |
          brew install swiftlint swift-format

      - name: SwiftLint
        run: swiftlint lint --strict src/

      - name: swift-format
        run: swift-format lint -r src/

      - name: Build
        run: |
          xcodebuild \
            -project src/MyApp.xcodeproj \
            -scheme MyApp \
            -destination 'platform=iOS Simulator,name=iPhone 15' \
            build

      - name: Test
        run: |
          xcodebuild test \
            -project src/MyApp.xcodeproj \
            -scheme MyApp \
            -destination 'platform=iOS Simulator,name=iPhone 15'
```

> プロジェクトが Xcode Cloud を採用する場合は `ci_scripts/` を活用してください。

#### 3. リリースの自動化(任意)

- **Fastlane**: TestFlight / App Store への配信を `fastlane release` などにまとめる
- バージョニング: `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` を Fastlane の `increment_build_number` などで管理

### 導入効果

- ローカル + CI で二重に品質チェックが走る
- PR 作成時に自動でビルド・テストが流れ、マージ前に品質を担保
- リリース手順が属人化しない

## チェックリスト

- [ ] ブランチ戦略が決まっている
- [ ] コミットメッセージ規約(Conventional Commits)が共有されている
- [ ] PR テンプレートが用意されている
- [ ] テストの種類とカバレッジ目標が設定されている
- [ ] コードレビュープロセスが定義されている
- [ ] CI/CD パイプライン(macOS runner / Xcode Cloud)が構築されている
- [ ] SwiftLint / swift-format の設定が共有されている
- [ ] 配信(TestFlight / App Store)の手順が文書化されている
