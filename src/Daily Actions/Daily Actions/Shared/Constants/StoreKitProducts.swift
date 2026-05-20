import Foundation

/// App Store Connect で登録した自動更新サブスクリプション商品 ID。
///
/// この文字列は **App Store Connect 側の商品 ID と完全一致**している必要がある。
/// 変更する場合は両方を同時に更新すること。
enum StoreKitProducts {
    static let monthly = "com.tomohironakao.dailyactions.premium.monthly"
    static let yearly = "com.tomohironakao.dailyactions.premium.yearly"

    static let allProductIDs: Set<String> = [monthly, yearly]

    /// 商品 ID から `EntitlementStatus.Plan` への変換
    static func plan(for productID: String) -> EntitlementStatus.Plan? {
        switch productID {
        case monthly: .premiumMonthly
        case yearly:  .premiumYearly
        default:      nil
        }
    }
}
