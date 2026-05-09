import Foundation

struct EntitlementStatus: Codable, Equatable {
    enum Plan: String, Codable, Hashable {
        case free
        case premiumMonthly
        case premiumYearly

        var displayName: String {
            switch self {
            case .free: "Free"
            case .premiumMonthly: "Premium 月額"
            case .premiumYearly: "Premium 年額"
            }
        }
    }

    var plan: Plan
    var isActive: Bool
    var expirationDate: Date?
    var lastVerifiedAt: Date

    static let free = EntitlementStatus(
        plan: .free,
        isActive: true,
        expirationDate: nil,
        lastVerifiedAt: .distantPast
    )

    var isPremium: Bool { isActive && plan != .free }
}
