# Daily Actions リリース手順書

> 本書は、現状の MVP（広告・課金はダミー実装）を **App Store に提出するまで** の段取りをフェーズごとにまとめたものです。
> 詳細な技術手順（AdMob SDK 統合・StoreKit 2 移行のスニペット）は [`admob-storekit-setup.md`](./admob-storekit-setup.md) を参照してください。
> 集計ロジックの仕様は [`weekly-report-logic.md`](./weekly-report-logic.md) を参照してください。

---

## 全体像と所要時間の目安

| フェーズ | 内容 | 所要時間（目安） | 主担当 |
|---------|------|-----------------|--------|
| 0. 事前準備 | クレジットカード、アプリ名・運営者の決定 | 30 分 | ユーザー |
| 1. Apple Developer Program 加入 | 個人 99 USD/年。承認に 1〜2 営業日 | 30 分 + 待機 | ユーザー |
| 2. アプリ ID / バンドル ID 作成 | Apple Developer Portal で App ID を登録 | 15 分 | ユーザー |
| 3. AdMob 本番統合 | アカウント作成 → SDK 統合 → 広告ユニット ID 設定 | 半日 | ユーザー（コード差し替えは Claude） |
| 4. StoreKit 2 + Keychain 本番化 | App Store Connect で課金商品を登録 → 実装差し替え | 半日 | ユーザー（実装は Claude） |
| 5. 必須リーガル要素 | プライバシーポリシー / 利用規約 / Privacy Manifest / ATT | 1〜2 日 | ユーザー（雛形は Claude） |
| 6. App Store Connect でアプリ作成 | アプリ情報・カテゴリ・連絡先・年齢制限 | 1 時間 | ユーザー |
| 7. アセット準備 | スクリーンショット 6.7"、6.5"、5.5" の各3〜10 枚 | 半日〜1 日 | ユーザー |
| 8. TestFlight β配信 | ビルドアップロード → 内部テスター動作確認 | 1〜2 日 | ユーザー＋テスター |
| 9. 本番リリース申請 | App Privacy 申告 → 審査提出（通常 24〜48 時間） | 1 時間 + 待機 | ユーザー |

**合計**: 集中して進めれば **1 週間以内** で App Store 公開まで到達可能です。Apple の審査と Developer Program 承認の待ち時間を含めると **2 週間** 見ておくと安心です。

---

## Phase 0: 事前準備（ユーザー作業）

### 0-1. 必要なものを揃える

- [ ] Apple ID（個人または法人）
- [ ] クレジットカード（Apple Developer Program 99 USD/年 + AdMob 振込先）
- [ ] D-U-N-S 番号（**法人の場合のみ**。個人なら不要）
- [ ] アプリの公式名称（例: `Daily Actions`、商標確認推奨）
- [ ] 運営者名・連絡先メールアドレス（App Store 表示用）
- [ ] サポートサイト or 公開可能な GitHub Pages リポジトリ（プライバシーポリシー / 利用規約のホスト先）

### 0-2. バンドル ID の決定

例: `com.tomohironakao.dailyactions`（一意性が必要、ドメインを持っていれば逆順 + アプリ名）

> 一度 App Store に登録すると変更不可なので慎重に決めてください。

---

## Phase 1: Apple Developer Program 加入（ユーザー作業）

### 1-1. 加入手順

1. <https://developer.apple.com/programs/enroll/> にアクセス
2. Apple ID でサインイン（要 2 ファクタ認証）
3. 個人 / 組織を選択し、必要事項を入力
4. 99 USD（または 12,800 円）を支払い
5. メールで承認通知（通常 1〜2 営業日）

### 1-2. 承認後の確認

- [ ] <https://developer.apple.com/account/> で「Membership」がアクティブになっていることを確認
- [ ] Xcode の **Settings → Accounts** に Apple ID を追加し、「個人 / 組織のチームが見える」ことを確認

---

## Phase 2: バンドル ID とプロビジョニング（ユーザー + Claude）

### 2-1. App ID 作成（ユーザー作業）

1. Apple Developer Portal → **Certificates, IDs & Profiles → Identifiers → +**
2. 「App IDs」を選択 → Continue
3. Description: `Daily Actions`、Bundle ID: `com.tomohironakao.dailyactions`（Phase 0-2 で決めた値）
4. **Capabilities** で以下を有効化:
   - In-App Purchase（必須）
   - Push Notifications（不要、本MVPでは未使用）
5. Register

### 2-2. Xcode プロジェクトに反映（ユーザー作業）

1. Xcode で `src/Daily Actions/Daily Actions.xcodeproj` を開く
2. Project Navigator → `Daily Actions` ターゲット選択
3. **Signing & Capabilities** タブ:
   - Team: ユーザーの個人 / 組織を選択
   - Bundle Identifier: `com.tomohironakao.dailyactions`（Phase 2-1 と一致）
   - Automatically manage signing: ON
4. **General** タブ:
   - Display Name: `Daily Actions`
   - Version: `1.0.0`
   - Build: `1`

### 2-3. Capability 追加

`+ Capability` ボタンから:
- **In-App Purchase** 追加（StoreKit 2 用）

---

## Phase 3: AdMob 本番統合

> 詳細手順とスニペットは [`admob-storekit-setup.md` §1](./admob-storekit-setup.md) を参照。

### 3-1. AdMob アカウント開設（ユーザー作業 / 30 分）

1. <https://admob.google.com/> にサインアップ
2. アプリ追加 → iOS、未公開を選択
3. **AdMob アプリ ID** を控える（例: `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`）
4. 広告ユニット作成 → 「バナー」（1 ユニットでも 3 ユニットでも可）
5. **広告ユニット ID** を控える

### 3-2. AdMob SDK 統合（ユーザー作業 / Xcode）

Xcode の File → Add Package Dependencies で:
```
URL: https://github.com/googleads/swift-package-manager-google-mobile-ads
Version: Up to Next Major Version → 11.0.0
Target: Daily Actions
```

### 3-3. Info.plist 編集（ユーザー作業）

`Info.plist` に以下を追加:

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY</string>

<key>SKAdNetworkItems</key>
<array>
  <!-- AdMob 公式リストから貼り付け：
       https://developers.google.com/admob/ios/ios14#skadnetwork -->
</array>

<key>NSUserTrackingUsageDescription</key>
<string>あなたに最適な広告を表示するために、識別子の利用を許可してください。許可しない場合も基本機能は変わりません。</string>
```

### 3-4. コード差し替え（Claude に依頼可）

ユーザーが「AdMob 統合してください」と指示すれば、Claude が以下を実装:
- `Daily_ActionsApp.swift` で `GADMobileAds.sharedInstance().start(...)`
- `Shared/Components/BannerAdContainer.swift` を `UIViewRepresentable` でラップした本物のバナー実装に差し替え
- ATT プロンプト処理の追加

---

## Phase 4: StoreKit 2 本番化

> 詳細スニペットは [`admob-storekit-setup.md` §2](./admob-storekit-setup.md) を参照。

### 4-1. App Store Connect で課金商品を登録（ユーザー作業）

1. <https://appstoreconnect.apple.com/> → マイ App
2. **Phase 6 でアプリを作成した後**、「機能 → App 内課金」へ
3. 「自動更新サブスクリプション」を選択
4. 商品 ID:
   - `com.tomohironakao.dailyactions.premium.monthly`（500 円 / 月）
   - `com.tomohironakao.dailyactions.premium.yearly`（4,800 円 / 年）
5. サブスクリプショングループ名: `Daily Actions Premium`
6. ローカライズ表示名と説明・スクリーンショットを入力
7. 審査用メモ（テスト用 Apple ID 等）を入力

> Phase 6 でアプリ作成が必要なため、StoreKit 設定はそれ以降に着手します。

### 4-2. ローカル開発用 StoreKit Configuration File（ユーザー作業 / Xcode）

Xcode で:
1. File → New → File → iOS → **StoreKit Configuration File**
2. ファイル名: `Configuration.storekit`
3. Configuration File 内に同じ商品 ID と価格を登録
4. Edit Scheme → Run → Options → StoreKit Configuration: `Configuration.storekit` を選択
5. これでサンドボックスで購入フローを実機なしでテスト可能

### 4-3. コード差し替え（Claude に依頼可）

ユーザーが「StoreKit 2 + Keychain 本番化してください」と指示すれば、Claude が以下を実装:
- `Core/Services/EntitlementService.swift` を StoreKit 2 ベースに置換（`Transaction.updates` リスナー、`Product.purchase()`、`Transaction.currentEntitlements` 走査）
- `Core/Repositories/EntitlementRepository.swift` を Keychain 実装に置換
- 既存テストの修正

---

## Phase 5: リーガル要素・Privacy Manifest

App Store 審査で**必須**になる項目です。

### 5-1. プライバシーポリシー（ユーザー作業）

- 収集データ（IDFA、利用状況、診断情報）と用途を明記
- ホスト先: GitHub Pages、Notion 公開ページ、自サイトなど
- URL を控える（例: `https://your-domain.example.com/dailyactions/privacy`）

> 雛形が必要なら、Claude にプライバシーポリシーのテンプレート（日本語/英語）を生成依頼可能です。

### 5-2. 利用規約（**サブスクリプションには必須**）

Apple の規定では「自動更新サブスクを提供するアプリは EULA への同意が Paywall 必須」。
- Apple 標準 EULA を使うか、独自 EULA を作成
- 独自にする場合は Apple のテンプレートを参考に作成

### 5-3. Privacy Manifest（iOS 17+ から必須）

`Daily Actions` ターゲット直下に **`PrivacyInfo.xcprivacy`** を追加（Xcode で File → New → File → Resource → App Privacy File）。

> Claude に「Privacy Manifest を作成してください」と指示すれば、本アプリの利用 API（`UserDefaults`、`NSDate`、Keychain など）をスキャンして必要な記述を生成します。

### 5-4. ATT（App Tracking Transparency）プロンプト実装（Claude に依頼可）

AdMob 統合と同時に対応すべき項目。`OnboardingViewModel.complete()` で `ATTrackingManager.requestTrackingAuthorization` を呼ぶ。

### 5-5. Settings / Paywall への規約リンク追加（Claude に依頼可）

Phase 5-1, 5-2 で確定した URL を:
- `PaywallView` の「利用規約 / プライバシーポリシー」リンク部に設置
- `SettingsView` のフッターにも設置

---

## Phase 6: App Store Connect でアプリ作成（ユーザー作業）

### 6-1. 新規 App 作成

1. App Store Connect → マイ App → 「+」→ 新規 App
2. プラットフォーム: iOS
3. 名前: `Daily Actions`
4. プライマリ言語: 日本語
5. バンドル ID: Phase 2-1 で作成した ID を選択
6. SKU: 任意の文字列（例: `dailyactions_001`）
7. ユーザーアクセス: フルアクセス

### 6-2. アプリ情報入力

- **カテゴリ**: プライマリ「ヘルスケア / フィットネス」または「ライフスタイル」
- **副題**: 「最小タップで習慣を積み上げる」（30 文字以内）
- **キーワード**: `習慣,継続,ハビット,ルーティン,健康,目標` 等（100 文字以内）
- **サポート URL**: Phase 5-1 のドメイン
- **マーケティング URL**: 任意

### 6-3. プライバシー設定（App Privacy）

「App プライバシー」セクションで以下を申告:

| データ種別 | 用途 | リンク有無 |
|----------|------|----------|
| 識別子（IDFA） | 広告 | アプリと連携しない（ATT 許可時のみ収集） |
| 利用状況データ | プロダクト改善 | アプリと連携しない |
| 診断データ（クラッシュ） | 不具合修正 | アプリと連携しない |

### 6-4. 年齢制限

- 17+ 不要（広告なしの場合）
- AdMob 入っているので **17+** または **4+ + 「広告あり」** を申告
- 本アプリは「4+」「広告あり」を推奨

---

## Phase 7: アセット準備（ユーザー作業）

### 7-1. アプリアイコン

✅ 既に `AppIcon.appiconset` に Light / Dark / Tinted の 1024×1024 が登録済み。

### 7-2. スクリーンショット

App Store Connect で各サイズのスクリーンショットが必要:
- iPhone 6.9"（必須）: 例 iPhone 17 Pro Max
- iPhone 6.5"（必須）: 例 iPhone 15 Plus
- iPhone 5.5"（推奨、古いデバイス用）

撮影方法:
1. Xcode シミュレータで該当機種を起動
2. アプリを起動し、各画面で `Cmd + S`（シミュレータの File → Screenshot）
3. 推奨スクリーン:
   - 起動直後（オンボーディング）
   - アクションタブ（習慣リスト + 達成済）
   - 月間カレンダー
   - 週間レポート
   - 設定（プラン状態）
   - Paywall

### 7-3. プレビュー動画（任意・推奨）

- 30 秒以内
- iPhone シミュレータで撮影 + iMovie 編集

---

## Phase 8: TestFlight β配信（ユーザー作業）

### 8-1. アーカイブとアップロード

1. Xcode で Scheme: `Daily Actions`、Destination: `Any iOS Device`
2. Product → Archive
3. Organizer が開いたら、`Distribute App` → `App Store Connect` → `Upload`
4. アップロード完了後、App Store Connect の「TestFlight」タブで処理待ち（10〜30 分）

### 8-2. 内部テスト

1. App Store Connect → TestFlight → 内部テスター追加
2. 自分自身を追加してインストール
3. 動作確認:
   - [ ] オンボーディング完了
   - [ ] 習慣登録〜削除〜アーカイブ
   - [ ] Done / Skip 切り替えと音
   - [ ] 過去日付スワイプ
   - [ ] 月間カレンダーの色分け
   - [ ] 週間レポートの数値が正しい
   - [ ] Sandbox での購入と復元
   - [ ] 広告表示（テスト ID で）

### 8-3. 外部テスト（任意）

- 100 人まで Apple ID で招待可能
- 外部テスター追加には Apple のレビュー（24 時間以内）が必要

---

## Phase 9: 本番リリース申請（ユーザー作業）

### 9-1. ビルド選択

App Store Connect → アプリ → 「App Store」タブ → 「Build」で TestFlight でアップロードしたビルドを選択

### 9-2. 審査用情報

- 連絡先（メールアドレス、電話番号）
- レビュー用 Apple ID（Sandbox テスター ID）
- レビュー用ノート（「このアプリは習慣管理アプリです。Premium のテスト購入には Sandbox アカウントを使用してください」など）

### 9-3. 価格と公開地域

- 無料（IAP あり）
- 公開地域: 日本のみ（または全世界）

### 9-4. 提出

「審査へ提出」ボタン → 通常 **24〜48 時間** で結果通知

### 9-5. 審査によくある拒否理由

- プライバシーポリシー URL が不正
- サブスク商品の表示が要件を満たさない（価格・期間の明示）
- IAP 商品の説明不足
- ATT 文言が「許可しないと使えません」のような誘導
- クラッシュ・基本機能の動作不良

→ 拒否されたらフィードバックを読んで修正・再提出（即日対応可能）

---

## リリース後の運用

### モニタリング

- App Store Connect の「アナリティクス」で DL 数・クラッシュ率
- AdMob ダッシュボードで広告収益
- App Store Connect → サブスクリプションで MRR

### アップデート

- 機能追加・バグ修正は Build 番号を上げて再アップロード
- マイナーアップデート（バグ修正のみ）は通常 24 時間以内に審査通過

---

## チェックリスト（リリース前最終確認）

### 技術
- [ ] バンドル ID が本番値
- [ ] AdMob 本番アプリ ID と広告ユニット ID
- [ ] StoreKit Configuration File は **Debug Scheme でのみ** 有効化（Release では無効）
- [ ] `EntitlementRepository` が Keychain 実装
- [ ] `EntitlementService` が StoreKit 2 本実装
- [ ] ATT プロンプトが初回起動時に表示される
- [ ] Privacy Manifest (`PrivacyInfo.xcprivacy`) が含まれている

### コンテンツ
- [ ] スクリーンショット 6.7" + 6.5" 各 3〜10 枚
- [ ] アプリ説明文・キーワード入力済
- [ ] プライバシーポリシー URL 公開済 + App Store Connect に登録
- [ ] 利用規約（EULA）URL 公開済 + Paywall に表示
- [ ] App Privacy（Nutrition Label）申告済
- [ ] 年齢制限選択済

### 動作
- [ ] iPhone 17 シミュレータでクラッシュなし起動
- [ ] iOS 17 / 26 双方で表示崩れなし（実機推奨）
- [ ] Sandbox アカウントで購入・復元成功
- [ ] AdMob テスト広告が表示される
- [ ] サイレントモードで効果音停止、ハプティック継続

---

## 推奨される進め方

1. **Phase 0 → 1 → 2 を即着手**（待ち時間が長いため）
2. 待っている間に **Phase 5（プライバシーポリシー・利用規約）** をユーザー側で執筆
3. Apple Developer Program 承認後、**Phase 3（AdMob）** と **Phase 4 のローカル設定（StoreKit Configuration File）** を並行
4. **Phase 6（App Store Connect でアプリ作成）** の後に **Phase 4 の本番側商品登録**
5. **Phase 7 → 8（TestFlight）** で十分検証
6. **Phase 9（審査提出）**

各フェーズで「Claude に依頼可」と明記された作業はチャットで指示してください。コード差し替えやテスト追加、Privacy Manifest 生成などは即座に対応できます。
