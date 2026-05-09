import Foundation

@MainActor
protocol PaywallPromptManagerProtocol: AnyObject {
    func notifyDoneRecorded()
    func notifyWeeklyAchieved()
    /// セッション内で 1 回だけ true を返す。Premium 中は常に false
    func consumePromptTriggerIfNeeded() -> PaywallPromptReason?
    func resetSession()
}

enum PaywallPromptReason: Equatable {
    case streakOfDones
    case weeklyAchievement
}
