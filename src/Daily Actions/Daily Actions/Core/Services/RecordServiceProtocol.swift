import Foundation

struct ToggleResult: Equatable {
    let newStatus: RecordStatus
    let feedbackLevel: FeedbackLevel
    let currentStreak: Int
    let weeklyTargetReachedJustNow: Bool
}

@MainActor
protocol RecordServiceProtocol: AnyObject {
    /// Done のトグル（Undone↔Done）
    func toggleDone(habitId: UUID, date: Date) throws -> ToggleResult
    func markSkip(habitId: UUID, date: Date) throws
    func markUndone(habitId: UUID, date: Date) throws
}
