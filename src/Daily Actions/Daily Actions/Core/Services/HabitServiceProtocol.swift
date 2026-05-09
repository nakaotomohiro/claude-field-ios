import Foundation

struct CreateHabitData: Equatable {
    var name: String
    var genreReference: HabitGenreReference
    var estimatedMinutes: Int?
    var weeklyTargetCount: Int

    /// 旧 API（builtin のみ）の互換コンビニエンスイニシャライザ
    init(name: String, genre: HabitGenre, estimatedMinutes: Int?, weeklyTargetCount: Int) {
        self.name = name
        self.genreReference = .builtin(genre)
        self.estimatedMinutes = estimatedMinutes
        self.weeklyTargetCount = weeklyTargetCount
    }

    init(name: String, genreReference: HabitGenreReference, estimatedMinutes: Int?, weeklyTargetCount: Int) {
        self.name = name
        self.genreReference = genreReference
        self.estimatedMinutes = estimatedMinutes
        self.weeklyTargetCount = weeklyTargetCount
    }
}

struct UpdateHabitData: Equatable {
    var id: UUID
    var name: String
    var genreReference: HabitGenreReference
    var estimatedMinutes: Int?
    var weeklyTargetCount: Int
}

struct HabitWithTodayStatus: Identifiable, Equatable {
    let habit: Habit
    let genreReference: HabitGenreReference
    let todayStatus: RecordStatus
    let currentStreak: Int

    var id: UUID { habit.id }

    static func == (lhs: HabitWithTodayStatus, rhs: HabitWithTodayStatus) -> Bool {
        lhs.habit.id == rhs.habit.id
            && lhs.genreReference == rhs.genreReference
            && lhs.todayStatus == rhs.todayStatus
            && lhs.currentStreak == rhs.currentStreak
    }
}

@MainActor
protocol HabitServiceProtocol: AnyObject {
    func fetchAll(includeArchived: Bool) throws -> [Habit]
    func fetchTodayList(today: Date) throws -> [HabitWithTodayStatus]
    func create(_ data: CreateHabitData) throws -> Habit
    func update(_ data: UpdateHabitData) throws
    func archive(id: UUID) throws
    func unarchive(id: UUID) throws
    func delete(id: UUID) throws
    func reorder(orderedIds: [UUID]) throws
}

/// 無料プランの登録上限
enum HabitLimits {
    static let freePlanMaximum = 5
}
