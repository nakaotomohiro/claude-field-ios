import Foundation

struct WeeklyReport: Equatable {
    let weekStart: Date
    let weekEnd: Date
    let progresses: [WeeklyProgressCalculator.HabitProgress]
    let overallRatio: Double
    let previousOverallRatio: Double
}

struct GenreCount: Identifiable, Equatable {
    let reference: HabitGenreReference
    let count: Int
    var id: String { reference.rawIdentifier }
}

struct OverallReport: Equatable {
    let totalDoneCount: Int
    let longestStreakAcrossHabits: Int
    /// 直近の1週間ベースで計算した全体達成率（MVP では「全期間」ではなく週次集計を表示）
    let currentWeekRatio: Double
    let perGenreCounts: [GenreCount]
}

@MainActor
protocol ReportServiceProtocol: AnyObject {
    func weeklyReport(today: Date) throws -> WeeklyReport
    /// 無料ユーザー向け: 直近1週間に絞った全体レポート
    func overallReport(today: Date, restrictedToRecentWeek: Bool) throws -> OverallReport
    /// 月間カレンダー（指定月の 6×7 グリッド）
    func monthlyReport(monthAnchor: Date, today: Date) throws -> MonthlyAchievementCalculator.MonthlyData
}
