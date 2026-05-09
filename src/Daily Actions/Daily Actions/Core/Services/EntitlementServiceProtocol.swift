import Foundation

@MainActor
protocol EntitlementServiceProtocol: AnyObject {
    var current: EntitlementStatus { get }
    func refresh() async
    func purchase(plan: EntitlementStatus.Plan) async throws
    func restore() async throws

    /// DEBUG ビルドのみ用: テスト目的で Premium 状態を切替
    func setDebugPlan(_ plan: EntitlementStatus.Plan)
}
