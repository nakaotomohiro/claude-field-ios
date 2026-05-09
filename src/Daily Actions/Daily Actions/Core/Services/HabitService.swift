import Foundation

@MainActor
final class HabitService: HabitServiceProtocol {
    private let habitRepository: HabitRepositoryProtocol
    private let recordRepository: DailyRecordRepositoryProtocol
    private let entitlementService: EntitlementServiceProtocol
    private let customGenreService: CustomGenreServiceProtocol
    private let streakCalculator = StreakCalculator()
    private let calendar: Calendar

    init(
        habitRepository: HabitRepositoryProtocol,
        recordRepository: DailyRecordRepositoryProtocol,
        entitlementService: EntitlementServiceProtocol,
        customGenreService: CustomGenreServiceProtocol,
        calendar: Calendar = .current
    ) {
        self.habitRepository = habitRepository
        self.recordRepository = recordRepository
        self.entitlementService = entitlementService
        self.customGenreService = customGenreService
        self.calendar = calendar
    }

    func fetchAll(includeArchived: Bool) throws -> [Habit] {
        try habitRepository.findAll(includeArchived: includeArchived)
    }

    func fetchTodayList(today: Date = .now) throws -> [HabitWithTodayStatus] {
        let habits = try habitRepository.findAll(includeArchived: false)
        let todayStart = calendar.startOfDay(for: today)
        let lookup = customGenreService.customLookup()
        return try habits.map { habit in
            let todayRecord = try recordRepository.find(habitId: habit.id, date: todayStart)
            let last30 = try recordRepository.findInRange(
                habitId: habit.id,
                start: todayStart.advanced(byDays: -30, calendar: calendar),
                end: todayStart.advanced(byDays: 1, calendar: calendar)
            )
            let streak = streakCalculator.currentStreak(records: last30, today: todayStart, calendar: calendar)
            return HabitWithTodayStatus(
                habit: habit,
                genreReference: habit.genreReference(customLookup: lookup),
                todayStatus: todayRecord?.status ?? .undone,
                currentStreak: streak
            )
        }
    }

    func create(_ data: CreateHabitData) throws -> Habit {
        try Self.validate(name: data.name, weeklyTargetCount: data.weeklyTargetCount, estimatedMinutes: data.estimatedMinutes)

        if !entitlementService.current.isPremium {
            let count = try habitRepository.count(includeArchived: false)
            if count >= HabitLimits.freePlanMaximum {
                throw AppError.freeLimitExceeded(limit: HabitLimits.freePlanMaximum)
            }
        }

        let nextSortOrder = (try habitRepository.findAll(includeArchived: true).map(\.sortOrder).max() ?? -1) + 1
        let habit = Habit(
            name: data.name.trimmingCharacters(in: .whitespacesAndNewlines),
            genre: .other,   // 一旦 builtin で初期化（直後に genreRaw を上書き）
            estimatedMinutes: data.estimatedMinutes,
            weeklyTargetCount: data.weeklyTargetCount,
            sortOrder: nextSortOrder
        )
        habit.genreRaw = data.genreReference.rawIdentifier
        try habitRepository.insert(habit)
        return habit
    }

    func update(_ data: UpdateHabitData) throws {
        try Self.validate(name: data.name, weeklyTargetCount: data.weeklyTargetCount, estimatedMinutes: data.estimatedMinutes)
        guard let habit = try habitRepository.findById(data.id) else {
            throw AppError.habitNotFound(id: data.id)
        }
        habit.name = data.name.trimmingCharacters(in: .whitespacesAndNewlines)
        habit.genreRaw = data.genreReference.rawIdentifier
        habit.estimatedMinutes = data.estimatedMinutes
        habit.weeklyTargetCount = data.weeklyTargetCount
        try habitRepository.update(habit)
    }

    func archive(id: UUID) throws {
        guard let habit = try habitRepository.findById(id) else {
            throw AppError.habitNotFound(id: id)
        }
        habit.isArchived = true
        try habitRepository.update(habit)
    }

    func unarchive(id: UUID) throws {
        guard let habit = try habitRepository.findById(id) else {
            throw AppError.habitNotFound(id: id)
        }
        habit.isArchived = false
        try habitRepository.update(habit)
    }

    func delete(id: UUID) throws {
        try habitRepository.delete(id: id)
    }

    func reorder(orderedIds: [UUID]) throws {
        try habitRepository.updateSortOrders(orderedIds)
    }

    // MARK: - Validation

    private static func validate(name: String, weeklyTargetCount: Int, estimatedMinutes: Int?) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AppError.validation(field: "name", message: "習慣名を入力してください")
        }
        guard trimmed.count <= 30 else {
            throw AppError.validation(field: "name", message: "習慣名は30文字以内で入力してください")
        }
        guard (1...7).contains(weeklyTargetCount) else {
            throw AppError.validation(field: "weeklyTargetCount", message: "週目標回数は 1〜7 の範囲で指定してください")
        }
        if let minutes = estimatedMinutes {
            guard (1...480).contains(minutes) else {
                throw AppError.validation(field: "estimatedMinutes", message: "所要時間は 1〜480 分の範囲で指定してください")
            }
        }
    }
}
