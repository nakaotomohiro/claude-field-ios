import Foundation
import Observation
import StoreKit

/// StoreKit 2 ベースの本実装。
///
/// - 起動時に `Transaction.currentEntitlements` を走査して購入状態を復元
/// - バックグラウンドで `Transaction.updates` を監視し、自動更新等の変化を反映
/// - DEBUG ビルドでは `setDebugPlan` で Sandbox なしでも切替可能
@MainActor
@Observable
final class EntitlementService: EntitlementServiceProtocol {
    private(set) var current: EntitlementStatus

    private let repository: EntitlementRepositoryProtocol
    /// `deinit`（nonisolated）から cancel するため `nonisolated(unsafe)`。
    /// `@ObservationIgnored` を併用して `@Observable` の追跡対象から除外する。
    /// `Task` の cancel 自体はスレッドセーフのため安全。
    @ObservationIgnored
    nonisolated(unsafe) private var updatesTask: Task<Void, Never>?

    init(repository: EntitlementRepositoryProtocol) {
        self.repository = repository
        self.current = repository.load()
        startTransactionListener()
        Task { [weak self] in
            await self?.refresh()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func refresh() async {
        await syncFromCurrentEntitlements()
    }

    func purchase(plan: EntitlementStatus.Plan) async throws {
        guard plan != .free else {
            throw AppError.purchase(message: "無効なプランです")
        }
        let productID = (plan == .premiumYearly) ? StoreKitProducts.yearly : StoreKitProducts.monthly

        let products: [Product]
        do {
            products = try await Product.products(for: [productID])
        } catch {
            throw AppError.purchase(message: "商品情報の取得に失敗しました: \(error.localizedDescription)")
        }
        guard let product = products.first else {
            throw AppError.purchase(message: "商品情報が見つかりませんでした")
        }

        let result: Product.PurchaseResult
        do {
            result = try await product.purchase()
        } catch {
            throw AppError.purchase(message: error.localizedDescription)
        }

        switch result {
        case .success(let verification):
            switch verification {
            case .verified(let transaction):
                await applyTransaction(transaction)
                await transaction.finish()
            case .unverified(_, let error):
                throw AppError.purchase(message: "トランザクション検証に失敗しました: \(error.localizedDescription)")
            }
        case .userCancelled:
            throw AppError.purchaseCancelled
        case .pending:
            throw AppError.purchase(message: "購入が承認待ちです（家族の承認等）")
        @unknown default:
            throw AppError.purchase(message: "未知のエラーが発生しました")
        }
    }

    func restore() async throws {
        do {
            try await AppStore.sync()
        } catch {
            throw AppError.purchase(message: "購入履歴の同期に失敗しました: \(error.localizedDescription)")
        }
        await syncFromCurrentEntitlements()
    }

    func setDebugPlan(_ plan: EntitlementStatus.Plan) {
        #if DEBUG
        let status: EntitlementStatus
        switch plan {
        case .free:
            status = .free
        case .premiumMonthly, .premiumYearly:
            let monthsToAdd = (plan == .premiumYearly) ? 12 : 1
            status = EntitlementStatus(
                plan: plan,
                isActive: true,
                expirationDate: Calendar.current.date(byAdding: .month, value: monthsToAdd, to: .now),
                lastVerifiedAt: .now
            )
        }
        repository.save(status)
        current = status
        #endif
    }

    // MARK: - Private

    /// バックグラウンドでトランザクション更新を監視
    private func startTransactionListener() {
        updatesTask = Task.detached { [weak self] in
            for await verification in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = verification {
                    await self.applyTransaction(transaction)
                    await transaction.finish()
                }
            }
        }
    }

    /// 現在有効な購入を再走査して `current` を更新
    private func syncFromCurrentEntitlements() async {
        var foundPlan: EntitlementStatus.Plan = .free
        var expiration: Date?

        for await verification in Transaction.currentEntitlements {
            guard case .verified(let transaction) = verification else { continue }

            // 年額が見つかったら優先（より長期のため）
            if transaction.productID == StoreKitProducts.yearly {
                foundPlan = .premiumYearly
                expiration = transaction.expirationDate
                break
            } else if transaction.productID == StoreKitProducts.monthly && foundPlan != .premiumYearly {
                foundPlan = .premiumMonthly
                expiration = transaction.expirationDate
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

    /// 単一トランザクションをアプリの状態に反映
    private func applyTransaction(_ transaction: Transaction) async {
        guard let plan = StoreKitProducts.plan(for: transaction.productID) else { return }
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
