import Foundation
import Observation

@MainActor
@Observable
final class PaywallViewModel {
    var selectedPlan: EntitlementStatus.Plan = .premiumYearly
    private(set) var isPurchasing = false
    private(set) var errorMessage: String?
    private(set) var didPurchase = false

    private let entitlementService: EntitlementServiceProtocol
    let promotionMessage: String?

    init(entitlementService: EntitlementServiceProtocol, promotionMessage: String? = nil) {
        self.entitlementService = entitlementService
        self.promotionMessage = promotionMessage
    }

    var isAlreadyPremium: Bool { entitlementService.current.isPremium }

    func purchase() async {
        guard !isPurchasing else { return }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            try await entitlementService.purchase(plan: selectedPlan)
            didPurchase = true
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func restore() async {
        do {
            try await entitlementService.restore()
            if entitlementService.current.isPremium {
                didPurchase = true
            }
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }
}
