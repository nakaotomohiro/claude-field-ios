import Foundation

@MainActor
final class RecordService: RecordServiceProtocol {
    private let habitRepository: HabitRepositoryProtocol
    private let recordRepository: DailyRecordRepositoryProtocol
    private let settingsRepository: UserSettingsRepositoryProtocol
    private let streakCalculator = StreakCalculator()
    private let feedbackDeterminer = FeedbackLevelDeterminer()
    private let calendar: Calendar

    init(
        habitRepository: HabitRepositoryProtocol,
        recordRepository: DailyRecordRepositoryProtocol,
        settingsRepository: UserSettingsRepositoryProtocol,
        calendar: Calendar = .current
    ) {
        self.habitRepository = habitRepository
        self.recordRepository = recordRepository
        self.settingsRepository = settingsRepository
        self.calendar = calendar
    }

    func toggleDone(habitId: UUID, date: Date) throws -> ToggleResult {
        guard let habit = try habitRepository.findById(habitId) else {
            throw AppError.habitNotFound(id: habitId)
        }
        let todayStart = calendar.startOfDay(for: date)
        let existing = try recordRepository.find(habitId: habitId, date: todayStart)
        let wasDone = existing?.status == .done

        // Done → Undone（巻き戻し）の場合
        if wasDone {
            try recordRepository.deleteRecord(habitId: habitId, date: todayStart)
            let updatedRecords = try fetchStreakWindow(habitId: habitId, today: todayStart)
            let streak = streakCalculator.currentStreak(records: updatedRecords, today: todayStart, calendar: calendar)
            return ToggleResult(
                newStatus: .undone,
                feedbackLevel: .none,
                currentStreak: streak,
                weeklyTargetReachedJustNow: false
            )
        }

        // 操作前の週 Done 件数を計算（weeklyAchieved の境界判定用）
        let weekCalendar = Calendar.makeAppCalendar(weekStartDay: settingsRepository.load().weekStartDay)
        let weekRange = weekCalendar.weekRange(for: todayStart)
        let weekRecordsBefore = try recordRepository.findInRange(habitId: habitId, start: weekRange.lowerBound, end: weekRange.upperBound)
        let weekDoneCountBefore = weekRecordsBefore.filter { $0.status == .done }.count

        // Undone or Skip → Done
        _ = try recordRepository.upsert(habit: habit, date: todayStart, status: .done)

        let weekRecordsAfter = try recordRepository.findInRange(habitId: habitId, start: weekRange.lowerBound, end: weekRange.upperBound)
        let weekDoneCountAfter = weekRecordsAfter.filter { $0.status == .done }.count

        let streakRecords = try fetchStreakWindow(habitId: habitId, today: todayStart)
        let streak = streakCalculator.currentStreak(records: streakRecords, today: todayStart, calendar: calendar)

        let yesterdayRecord = try recordRepository.find(habitId: habitId, date: weekCalendar.previousDay(of: todayStart))

        let level = feedbackDeterminer.determine(
            FeedbackLevelDeterminer.Input(
                isNewlyDone: true,
                yesterdayStatus: yesterdayRecord?.status,
                weekDoneCountBeforeToggle: weekDoneCountBefore,
                weekDoneCountAfterThisToggle: weekDoneCountAfter,
                weeklyTargetCount: habit.weeklyTargetCount,
                streakIncludingToday: streak
            )
        )

        return ToggleResult(
            newStatus: .done,
            feedbackLevel: level,
            currentStreak: streak,
            weeklyTargetReachedJustNow: level == .weeklyAchieved
        )
    }

    func markSkip(habitId: UUID, date: Date) throws {
        guard let habit = try habitRepository.findById(habitId) else {
            throw AppError.habitNotFound(id: habitId)
        }
        _ = try recordRepository.upsert(habit: habit, date: date, status: .skip)
    }

    func markUndone(habitId: UUID, date: Date) throws {
        try recordRepository.deleteRecord(habitId: habitId, date: date)
    }

    private func fetchStreakWindow(habitId: UUID, today: Date) throws -> [DailyRecord] {
        // 連続最大値の現実的な上限として 365 日分を取得
        let start = today.advanced(byDays: -365, calendar: calendar)
        let end = today.advanced(byDays: 1, calendar: calendar)
        return try recordRepository.findInRange(habitId: habitId, start: start, end: end)
    }
}
