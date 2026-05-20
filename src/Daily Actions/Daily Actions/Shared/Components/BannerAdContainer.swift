import SwiftUI
import GoogleMobileAds
import UIKit

/// `AdService.shouldShowAds` を確認して、AdMob のバナー広告を表示するコンテナ。
///
/// - Premium ユーザーには表示しない
/// - Debug ビルドでは Google 公式のテスト広告 ID を使用（`AdMobConfiguration` 参照）
/// - SDK の初期化は `Daily_ActionsApp.init()` で `MobileAds.shared.start()` を呼ぶ前提
struct BannerAdContainer: View {
    @Environment(\.container) private var container

    var body: some View {
        if let container, container.adService.shouldShowAds {
            BannerAdRepresentable(adUnitID: AdMobConfiguration.bannerUnitID)
                .frame(height: 50)
        } else {
            EmptyView()
        }
    }
}

/// `BannerView` を SwiftUI 上で扱うためのラッパー
private struct BannerAdRepresentable: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = currentRootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        // バナー自体は内部で広告を自動更新するため、特別な再構築は不要
    }

    /// 現在表示中の Window から rootViewController を取得
    private func currentRootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows.first(where: \.isKeyWindow)?.rootViewController
    }
}
