import Foundation

@MainActor
protocol AdServiceProtocol: AnyObject {
    /// 広告を表示すべきか（Premium 中は false）
    var shouldShowAds: Bool { get }
}
