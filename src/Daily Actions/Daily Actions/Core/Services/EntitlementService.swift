import Foundation
import Observation

/// MVP のダミー実装。StoreKit 2 連携は Post-MVP でユーザーが本実装に差し替える。
@MainActor
@Observable
final class EntitlementService: EntitlementServiceProtocol {
    private(set) var current: EntitlementStatus

    private let repository: EntitlementRepositoryProtocol

    init(repository: EntitlementRepositoryProtocol) {
        self.repository = repository
        self.current = repository.load()
    }

    func refresh() async {
        current = repository.load()
    }

    func purchase(plan: EntitlementStatus.Plan) async throws {
        guard plan != .free else {
            throw AppError.purchase(message: "無効なプランです")
        }
        // ダミー: 実際は Product.purchase() でトランザクション検証
        try await Task.sleep(for: .milliseconds(400))
        let status = EntitlementStatus(
            plan: plan,
            isActive: true,
            expirationDate: Calendar.current.date(byAdding: .month, value: plan == .premiumYearly ? 12 : 1, to: .now),
            lastVerifiedAt: .now
        )
        repository.save(status)
        current = status
    }

    func restore() async throws {
        // ダミー: 実装では Transaction.currentEntitlements を走査して反映
        try await Task.sleep(for: .milliseconds(300))
        current = repository.load()
    }

    func setDebugPlan(_ plan: EntitlementStatus.Plan) {
        let status: EntitlementStatus
        switch plan {
        case .free:
            status = .free
        case .premiumMonthly, .premiumYearly:
            status = EntitlementStatus(
                plan: plan,
                isActive: true,
                expirationDate: Calendar.current.date(byAdding: .month, value: plan == .premiumYearly ? 12 : 1, to: .now),
                lastVerifiedAt: .now
            )
        }
        repository.save(status)
        current = status
    }
}
