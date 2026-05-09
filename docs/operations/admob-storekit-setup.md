# AdMob / StoreKit 2 本番統合手順

> 本書は MVP 完成後、**実際に広告配信と課金を有効化する段階で必要なユーザー作業**をまとめた手順書である。
> Claude が直接実行できない外部サービス連携（Google AdMob 管理画面、App Store Connect、Apple Developer 証明書まわり）を中心に列挙する。

## 全体像

| 機能 | 現状（MVP） | 本実装 |
|------|------------|--------|
| 広告表示 | `PlaceholderBannerView` でダミーバナーを描画 | AdMob SDK + `GADBannerView` でバナー広告を配信 |
| 課金状態管理 | `EntitlementService` + `EntitlementRepository` のダミー実装（UserDefaults 保管） | StoreKit 2 + Keychain 保管 |
| プラン購入 | `PaywallView` から疑似的に成功する | StoreKit 2 の `Product.purchase()` を経由 |
| 同意取得（ATT） | 未実装 | 初回起動時に `ATTrackingManager.requestTrackingAuthorization` を呼ぶ |

---

## 1. AdMob 統合

### 1.1 Google AdMob アカウントとアプリ登録

1. <https://admob.google.com/> にアクセスし、Google アカウントでサインアップ
2. 「アプリ」→「アプリを追加」→ プラットフォーム iOS を選択
3. App Store にまだ公開していない場合は **「いいえ、まだ App Store に公開していません」** を選択
4. アプリ名 `Daily Actions` を入力
5. **AdMob アプリ ID**（例: `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY`）が発行される

### 1.2 広告ユニットの作成

各画面に1つずつバナーユニットを作成（または共通の1ユニットでも可）:

1. 「広告ユニット」→「広告ユニットを追加」→「バナー」
2. ユニット名: `daily-actions-today-banner` など
3. **広告ユニット ID**（例: `ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ`）をメモ
4. 必要に応じて Today / Report / Settings の 3 ユニットを作成

### 1.3 SPM で AdMob SDK を追加

Xcode で:

1. `File` → `Add Package Dependencies...`
2. URL に `https://github.com/googleads/swift-package-manager-google-mobile-ads` を入力
3. バージョン: `Up to Next Major` から `11.0.0` を指定
4. ターゲット: `Daily Actions`

### 1.4 `Info.plist` への設定追加

Xcode のプロジェクトナビゲータで `Info.plist` を開き、以下を追加（XML 直接編集の場合は対象キーに合わせて挿入）:

```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY</string>

<key>SKAdNetworkItems</key>
<array>
  <!-- AdMob が公開している SKAdNetworkID 一覧を貼り付ける -->
  <!-- 最新リスト: https://developers.google.com/admob/ios/ios14#skadnetwork -->
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>cstr6suwn9.skadnetwork</string>
  </dict>
  <!-- ... 他の ID も全て追加 ... -->
</array>

<key>NSUserTrackingUsageDescription</key>
<string>あなたに最適な広告を表示するために、識別子の利用を許可してください。許可しない場合も基本機能は変わりません。</string>
```

### 1.5 アプリ起動時の SDK 初期化

`Daily_ActionsApp.swift` の `init()` 末尾に以下を追加:

```swift
import GoogleMobileAds

// init() 内で
GADMobileAds.sharedInstance().start(completionHandler: nil)
```

### 1.6 `BannerAdContainer` を本物のバナーに差し替え

`Shared/Components/BannerAdContainer.swift` を以下のように書き換え:

```swift
import SwiftUI
import GoogleMobileAds
import UIKit

struct BannerAdContainer: View {
    @Environment(\.container) private var container
    let adUnitID: String   // 環境ごとに切替

    var body: some View {
        if let container, container.adService.shouldShowAds {
            BannerAdRepresentable(adUnitID: adUnitID)
                .frame(height: 50)
        } else {
            EmptyView()
        }
    }
}

private struct BannerAdRepresentable: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> GADBannerView {
        let banner = GADBannerView(adSize: GADAdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = UIApplication.shared
            .connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows.first(where: \.isKeyWindow)?.rootViewController
        banner.load(GADRequest())
        return banner
    }

    func updateUIView(_ uiView: GADBannerView, context: Context) {}
}
```

### 1.7 ATT プロンプトの実装

`Onboarding` 完了後または初回 `Today` 表示時に以下を呼ぶ:

```swift
import AppTrackingTransparency

@MainActor
func requestATTIfNeeded(settingsRepository: UserSettingsRepositoryProtocol) async {
    var settings = settingsRepository.load()
    guard !settings.hasShownATTPrompt else { return }
    if #available(iOS 14.5, *) {
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }
    settings.hasShownATTPrompt = true
    settingsRepository.save(settings)
}
```

呼び出し例（`OnboardingViewModel.complete()` の末尾、または `Daily_ActionsApp` の `task` 内）:

```swift
await requestATTIfNeeded(settingsRepository: container.settingsRepository)
```

### 1.8 開発時のテスト広告

開発・QA フェーズでは Google が公開している**テスト広告ユニット ID** を使うこと（本番ユニット ID で開発するとアカウント停止のリスクあり）:

- バナー: `ca-app-pub-3940256099942544/2934735716`

`Info.plist` の `GADApplicationIdentifier` も同様にテスト用 `ca-app-pub-3940256099942544~1458002511` を Debug ビルドでは使う運用が安全。

---

## 2. StoreKit 2 統合（課金）

### 2.1 Apple Developer Program 加入

- 個人 99 USD / 年 または法人で登録
- 加入完了まで通常 1〜2 営業日

### 2.2 App Store Connect でアプリ作成

1. <https://appstoreconnect.apple.com/> → 「マイ App」→「+」→「新規 App」
2. プラットフォーム: iOS
3. Bundle ID: `com.[your-organization].dailyactions` を選択（事前に Apple Developer Portal で作成）
4. SKU: 任意の識別子

### 2.3 サブスクリプション グループと商品の作成

1. 作成した App → 「機能」→「App 内課金」→「+」→「自動更新サブスクリプション」
2. 商品 ID:
   - `com.[your-organization].dailyactions.premium.monthly`
   - `com.[your-organization].dailyactions.premium.yearly`
3. サブスクリプション グループ名: `Daily Actions Premium`
4. 期間と価格:
   - 月額: 1か月、500円
   - 年額: 1年間、4,800円
5. ローカライズ表示名と説明を入力
6. 審査用情報（スクリーンショット、レビュー用備考）を準備

### 2.4 開発用 StoreKit Configuration File

ローカル開発のサンドボックステスト用:

1. Xcode で `File` → `New` → `File...` → `iOS` タブ → `StoreKit Configuration File`
2. ファイル名: `Configuration.storekit`
3. プロジェクトに追加し、Scheme 設定で有効化:
   - `Edit Scheme` → `Run` → `Options` → `StoreKit Configuration` で `Configuration.storekit` を選択
4. Configuration File に以下の商品を追加:
   - Auto-Renewable Subscription Group: `premium`
   - Subscription `com.[your-organization].dailyactions.premium.monthly` / 月額500円
   - Subscription `com.[your-organization].dailyactions.premium.yearly` / 年額4,800円

### 2.5 `EntitlementService` を本実装に差し替え

`Core/Services/EntitlementService.swift` を以下に書き換え（StoreKit 2 + Keychain）:

```swift
import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class EntitlementService: EntitlementServiceProtocol {
    private(set) var current: EntitlementStatus
    private let repository: EntitlementRepositoryProtocol
    private var updatesTask: Task<Void, Never>?

    static let monthlyProductID = "com.[your-organization].dailyactions.premium.monthly"
    static let yearlyProductID = "com.[your-organization].dailyactions.premium.yearly"

    init(repository: EntitlementRepositoryProtocol) {
        self.repository = repository
        self.current = repository.load()
        startTransactionListener()
    }

    deinit { updatesTask?.cancel() }

    func refresh() async {
        await syncCurrentEntitlements()
    }

    func purchase(plan: EntitlementStatus.Plan) async throws {
        guard plan != .free else {
            throw AppError.purchase(message: "無効なプランです")
        }
        let productID = plan == .premiumYearly ? Self.yearlyProductID : Self.monthlyProductID
        let products = try await Product.products(for: [productID])
        guard let product = products.first else {
            throw AppError.purchase(message: "商品が取得できませんでした")
        }

        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            switch verification {
            case .verified(let transaction):
                await transaction.finish()
                await applyTransaction(transaction, plan: plan)
            case .unverified(_, let error):
                throw AppError.purchase(message: error.localizedDescription)
            }
        case .userCancelled:
            throw AppError.purchaseCancelled
        case .pending:
            throw AppError.purchase(message: "購入が保留中です")
        @unknown default:
            throw AppError.purchase(message: "未知のエラー")
        }
    }

    func restore() async throws {
        try await AppStore.sync()
        await syncCurrentEntitlements()
    }

    func setDebugPlan(_ plan: EntitlementStatus.Plan) {
        // 本実装ではデバッグ切替を排除するか、StoreKit Configuration File 側で操作する
    }

    private func startTransactionListener() {
        updatesTask = Task { [weak self] in
            for await verification in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = verification {
                    let plan: EntitlementStatus.Plan =
                        transaction.productID == Self.yearlyProductID ? .premiumYearly : .premiumMonthly
                    await self.applyTransaction(transaction, plan: plan)
                    await transaction.finish()
                }
            }
        }
    }

    private func syncCurrentEntitlements() async {
        var foundPlan: EntitlementStatus.Plan = .free
        var expiration: Date?
        for await verification in Transaction.currentEntitlements {
            guard case .verified(let transaction) = verification else { continue }
            if transaction.productID == Self.yearlyProductID {
                foundPlan = .premiumYearly
                expiration = transaction.expirationDate
            } else if transaction.productID == Self.monthlyProductID {
                if foundPlan != .premiumYearly {
                    foundPlan = .premiumMonthly
                    expiration = transaction.expirationDate
                }
            }
        }
        let status = EntitlementStatus(
            plan: foundPlan,
            isActive: foundPlan != .free,
            expirationDate: expiration,
            lastVerifiedAt: .now
        )
        current = status
        repository.save(status)
    }

    private func applyTransaction(_ transaction: Transaction, plan: EntitlementStatus.Plan) async {
        let status = EntitlementStatus(
            plan: plan,
            isActive: true,
            expirationDate: transaction.expirationDate,
            lastVerifiedAt: .now
        )
        current = status
        repository.save(status)
    }
}
```

### 2.6 `EntitlementRepository` を Keychain ベースに差し替え

セキュリティ要件のため、課金状態の永続化は Keychain に統一する。

```swift
import Foundation
import Security

final class EntitlementRepository: EntitlementRepositoryProtocol, @unchecked Sendable {
    private let service = "com.[your-organization].dailyactions.entitlement"
    private let account = "current"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    func load() -> EntitlementStatus {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let decoded = try? decoder.decode(EntitlementStatus.self, from: data) else {
            return .free
        }
        return decoded
    }

    func save(_ status: EntitlementStatus) {
        guard let data = try? encoder.encode(status) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }
}
```

### 2.7 サンドボックステスト用の検証手順

1. App Store Connect → 「ユーザーとアクセス」→「Sandbox」→「テスター」→ テスト用 Apple ID を発行
2. シミュレータまたは実機で「設定」→「App Store」→「サンドボックスアカウント」にテスト用 ID でサインイン
3. アプリ内 `PaywallView` から購入を試行
4. 月額・年額・解約・再加入のシナリオをそれぞれ確認

### 2.8 App Privacy / Nutrition Label

App Store Connect の「App プライバシー」セクションで以下を申告:

- 識別子（IDFA）: 広告配信目的、アプリと連携しない（ATT 同意時のみ収集）
- 利用状況データ（記録イベント）: プロダクト改善目的、アプリと連携しない
- 診断データ（クラッシュ）: 不具合改善目的、アプリと連携しない
- 購入情報（StoreKit 2 トランザクション）: アプリ機能の提供目的、アプリと連携しない

---

## 3. リリース前の最終チェックリスト

- [ ] AdMob 本番 App ID が `Info.plist` に設定されている（テスト ID と取り違えていない）
- [ ] AdMob 本番ユニット ID が `BannerAdContainer` に設定されている
- [ ] SKAdNetworkItems が最新 ID 一覧で更新されている
- [ ] StoreKit Configuration File は **Debug Scheme でのみ** 有効化されている（Release では無効化）
- [ ] App Store Connect で月額・年額の自動更新サブスクリプション商品が「審査の準備完了」になっている
- [ ] サブスクリプション利用規約・プライバシーポリシーへのリンクが Paywall 画面に表示されている
- [ ] Sandbox テスターで月額・年額の購入と解約が機能する
- [ ] ATT ダイアログが初回起動時に1回だけ表示される
- [ ] App Privacy（Nutrition Label）が記入されている
- [ ] `EntitlementRepository` が Keychain 実装に差し替え済み
- [ ] 課金成功時に `AdService.shouldShowAds == false` となり、広告が即時非表示になる

---

## 4. 参考リンク

- AdMob iOS Quick Start: <https://developers.google.com/admob/ios/quick-start>
- AdMob SKAdNetwork ID 一覧: <https://developers.google.com/admob/ios/ios14#skadnetwork>
- StoreKit 2 公式ドキュメント: <https://developer.apple.com/documentation/storekit>
- ATT 公式ドキュメント: <https://developer.apple.com/documentation/apptrackingtransparency>
- App Store Review Guidelines: <https://developer.apple.com/app-store/review/guidelines/>
