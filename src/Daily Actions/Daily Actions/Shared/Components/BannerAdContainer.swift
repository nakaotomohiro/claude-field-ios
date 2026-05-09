import SwiftUI

/// `AdService.shouldShowAds` を確認して、広告領域を表示するコンテナ。
/// AdMob 統合後は `PlaceholderBannerView` を本物の `GADBannerView` ラッパーに差し替える。
struct BannerAdContainer: View {
    @Environment(\.container) private var container

    var body: some View {
        if let container, container.adService.shouldShowAds {
            PlaceholderBannerView()
        } else {
            EmptyView()
        }
    }
}
