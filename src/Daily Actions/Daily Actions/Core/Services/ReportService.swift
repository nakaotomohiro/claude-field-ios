import Foundation

@MainActor
final class ReportService: ReportServiceProtocol {
    private let habitRepository: HabitRepositoryProtocol
    private let recordRepository: DailyRecordRepositoryProtocol
    private let settingsRepository: UserSettingsRepositoryProtocol
    private let customGenreService: CustomGenreServiceProtocol
    private let streakCalculator = StreakCalculator()
    private let progressCalculator = WeeklyProgressCalculator()
    private let monthlyCalculator = MonthlyAchievementCalculator()
    private let calendar: Calendar

    init(
        habitRepository: HabitRepositoryProtocol,
        recordRepository: DailyRecordRepositoryProtocol,
        settingsRepository: UserSettingsRepositoryProtocol,
        customGenreService: CustomGenreServiceProtocol,
        calendar: Calendar = .current
    ) {
        self.habitRepository = habitRepository
        self.recordRepository = recordRepository
        self.settingsRepository = settingsRepository
        self.customGenreService = customGenreService
        self.calendar = calendar
    }

    func weeklyReport(today: Date) throws -> WeeklyReport {
        let weekStartDay = settingsRepository.load().weekStartDay
        let weekCalendar = Calendar.makeAppCalendar(weekStartDay: weekStartDay)

        let thisWeek = weekCalendar.weekRange(for: today)
        let lastWeekStart = weekCalendar.date(byAdding: .day, value: -7, to: thisWeek.lowerBound) ?? thisWeek.lowerBound
        let lastWeek = lastWeekStart..<thisWeek.lowerBound

        // 集計対象を「週起点 〜 本日まで」に絞る（未来日は集計しない）
        let todayStart = weekCalendar.startOfDay(for: today)
        let nextDayStart = weekCalendar.date(byAdding: .day, value: 1, to: todayStart) ?? todayStart
        let effectiveThisWeekEnd = min(thisWeek.upperBound, nextDayStart)
        let effectiveThisWeek = thisWeek.lowerBound..<effectiveThisWeekEnd

        let habits = try habitRepository.findAll(includeArchived: false)
        let thisWeekRecords = try recordRepository.findInRange(habitId: nil, start: effectiveThisWeek.lowerBound, end: effectiveThisWeek.upperBound)
        let lastWeekRecords = try recordRepository.findInRange(habitId: nil, start: lastWeek.lowerBound, end: lastWeek.upperBound)
        let lookup = customGenreService.customLookup()

        let progresses = habits.map {
            progressCalculator.compute(
                habit: $0,
                genreReference: $0.genreReference(customLookup: lookup),
                records: thisWeekRecords,
                weekRange: effectiveThisWeek,
                calendar: weekCalendar
            )
        }
        let lastWeekProgresses = habits.map {
            progressCalculator.compute(
                habit: $0,
                genreReference: $0.genreReference(customLookup: lookup),
                records: lastWeekRecords,
                weekRange: lastWeek,
                calendar: weekCalendar
            )
        }

        return WeeklyReport(
            weekStart: thisWeek.lowerBound,
            weekEnd: thisWeek.upperBound,
            progresses: progresses,
            overallRatio: progressCalculator.overallRatio(progresses),
            previousOverallRatio: progressCalculator.overallRatio(lastWeekProgresses)
        )
    }

    func overallReport(today: Date, restrictedToRecentWeek: Bool) throws -> OverallReport {
        let habits = try habitRepository.findAll(includeArchived: true)
        let todayStart = calendar.startOfDay(for: today)
        let lookup = customGenreService.customLookup()

        let rangeStart: Date
        let rangeEnd: Date = todayStart.advanced(byDays: 1, calendar: calendar)
        if restrictedToRecentWeek {
            rangeStart = todayStart.advanced(byDays: -6, calendar: calendar)
        } else {
            let earliestCreated = habits.map(\.createdAt).min() ?? todayStart
            rangeStart = min(calendar.startOfDay(for: earliestCreated), todayStart.advanced(byDays: -365, calendar: calendar))
        }

        let records = try recordRepository.findInRange(habitId: nil, start: rangeStart, end: rangeEnd)
        let doneRecords = records.filter { $0.status == .done }

        // ジャンル別カウント（HabitGenreReference 単位）
        var perGenreCounts: [String: GenreCount] = [:]
        for record in doneRecords {
            guard let habit = record.habit else { continue }
            let reference = habit.genreReference(customLookup: lookup)
            let key = reference.rawIdentifier
            if let existing = perGenreCounts[key] {
                perGenreCounts[key] = GenreCount(reference: existing.reference, count: existing.count + 1)
            } else {
                perGenreCounts[key] = GenreCount(reference: reference, count: 1)
            }
        }
        let perGenre = Array(perGenreCounts.values).sorted { $0.count > $1.count }

        // 最長連続: 各習慣で算出して最大
        let longestStreak: Int = habits.reduce(0) { acc, habit in
            let habitRecords = records.filter { $0.habit?.id == habit.id }
            return max(acc, streakCalculator.currentStreak(records: habitRecords, today: todayStart, calendar: calendar))
        }

        // 全体達成率（MVP では直近週ベース）
        let weekStartDay = settingsRepository.load().weekStartDay
        let weekCalendar = Calendar.makeAppCalendar(weekStartDay: weekStartDay)
        let week = weekCalendar.weekRange(for: today)
        let weekRecords = try recordRepository.findInRange(habitId: nil, start: week.lowerBound, end: week.upperBound)
        let progresses = habits
            .filter { !$0.isArchived }
            .map {
                progressCalculator.compute(
                    habit: $0,
                    genreReference: $0.genreReference(customLookup: lookup),
                    records: weekRecords,
                    weekRange: week,
                    calendar: weekCalendar
                )
            }
        let currentWeekRatio = progressCalculator.overallRatio(progresses)

        return OverallReport(
            totalDoneCount: doneRecords.count,
            longestStreakAcrossHabits: longestStreak,
            currentWeekRatio: currentWeekRatio,
            perGenreCounts: perGenre
        )
    }

    func monthlyReport(monthAnchor: Date, today: Date) throws -> MonthlyAchievementCalculator.MonthlyData {
        let weekStartDay = settingsRepository.load().weekStartDay
        var monthCalendar = calendar
        monthCalendar.firstWeekday = weekStartDay.calendarFirstWeekday

        let monthStart = monthCalendar.dateInterval(of: .month, for: monthAnchor)?.start
            ?? monthCalendar.startOfDay(for: monthAnchor)
        let nextMonthStart = monthCalendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
        // 6 行ぶん（前後の月含む）レコード取得範囲
        let firstWeekday = monthCalendar.component(.weekday, from: monthStart)
        let leadingOffset = (firstWeekday - monthCalendar.firstWeekday + 7) % 7
        let gridStart = monthCalendar.date(byAdding: .day, value: -leadingOffset, to: monthStart) ?? monthStart
        let gridEnd = monthCalendar.date(byAdding: .day, value: 42, to: gridStart) ?? nextMonthStart

        let habits = try habitRepository.findAll(includeArchived: true)
        let records = try recordRepository.findInRange(habitId: nil, start: gridStart, end: gridEnd)

        return monthlyCalculator.compute(
            monthAnchor: monthStart,
            today: today,
            weekStartDay: weekStartDay,
            habits: habits,
            records: records,
            calendar: monthCalendar
        )
    }
}
