import Foundation
import Observation

/// MVP のダミー実装。AdMob SDK 統合は Post-MVP（ユーザー作業）。
@MainActor
@Observable
final class AdService: AdServiceProtocol {
    private let entitlementService: EntitlementServiceProtocol

    init(entitlementService: EntitlementServiceProtocol) {
        self.entitlementService = entitlementService
    }

    var shouldShowAds: Bool {
        !entitlementService.current.isPremium
    }
}
