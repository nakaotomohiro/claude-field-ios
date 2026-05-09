import Foundation

/// Premium 訴求のソフトプロモーション制御。セッション内で過剰に表示しないよう調整する。
@MainActor
final class PaywallPromptManager: PaywallPromptManagerProtocol {
    private static let doneThreshold = 5

    private let entitlementService: EntitlementServiceProtocol
    private var doneCount: Int = 0
    private var weeklyAchievedFlag: Bool = false
    private var hasPromptedThisSession: Bool = false
    private var pendingReason: PaywallPromptReason?

    init(entitlementService: EntitlementServiceProtocol) {
        self.entitlementService = entitlementService
    }

    func notifyDoneRecorded() {
        guard !entitlementService.current.isPremium else { return }
        doneCount += 1
        if doneCount == Self.doneThreshold && pendingReason == nil && !hasPromptedThisSession {
            pendingReason = .streakOfDones
        }
    }

    func notifyWeeklyAchieved() {
        guard !entitlementService.current.isPremium else { return }
        if !weeklyAchievedFlag && !hasPromptedThisSession {
            weeklyAchievedFlag = true
            pendingReason = .weeklyAchievement
        }
    }

    func consumePromptTriggerIfNeeded() -> PaywallPromptReason? {
        guard !entitlementService.current.isPremium else { return nil }
        guard !hasPromptedThisSession else { return nil }
        guard let reason = pendingReason else { return nil }
        pendingReason = nil
        hasPromptedThisSession = true
        return reason
    }

    func resetSession() {
        doneCount = 0
        weeklyAchievedFlag = false
        hasPromptedThisSession = false
        pendingReason = nil
    }
}
