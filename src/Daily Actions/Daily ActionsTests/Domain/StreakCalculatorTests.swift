import XCTest
import SwiftData
@testable import Daily_Actions

final class StreakCalculatorTests: XCTestCase {
    private var calendar: Calendar!
    private var modelContainer: ModelContainer!
    private var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        cal.firstWeekday = 1
        calendar = cal

        let schema = Schema([Habit.self, DailyRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = ModelContext(modelContainer)
    }

    override func tearDown() {
        modelContext = nil
        modelContainer = nil
        calendar = nil
        super.tearDown()
    }

    @MainActor
    func test_currentStreak_emptyRecords_returnsZero() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let streak = sut.currentStreak(records: [], today: today, calendar: calendar)
        XCTAssertEqual(streak, 0)
    }

    @MainActor
    func test_currentStreak_consecutiveDones_returnsCorrectCount() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let habit = makeHabit()
        let records = [
            makeRecord(habit: habit, date: today, status: .done),
            makeRecord(habit: habit, date: today.advanced(byDays: -1, calendar: calendar), status: .done),
            makeRecord(habit: habit, date: today.advanced(byDays: -2, calendar: calendar), status: .done)
        ]
        let streak = sut.currentStreak(records: records, today: today, calendar: calendar)
        XCTAssertEqual(streak, 3)
    }

    @MainActor
    func test_currentStreak_undoneInBetween_terminatesStreak() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let habit = makeHabit()
        let records = [
            makeRecord(habit: habit, date: today, status: .done),
            // 前日のレコードなし（Undone）
            makeRecord(habit: habit, date: today.advanced(byDays: -2, calendar: calendar), status: .done)
        ]
        let streak = sut.currentStreak(records: records, today: today, calendar: calendar)
        XCTAssertEqual(streak, 1, "Undone（レコードなし）が連続を終了させる")
    }

    @MainActor
    func test_currentStreak_skipDoesNotResetStreak() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let habit = makeHabit()
        let records = [
            makeRecord(habit: habit, date: today, status: .done),
            makeRecord(habit: habit, date: today.advanced(byDays: -1, calendar: calendar), status: .skip),
            makeRecord(habit: habit, date: today.advanced(byDays: -2, calendar: calendar), status: .done)
        ]
        let streak = sut.currentStreak(records: records, today: today, calendar: calendar)
        XCTAssertEqual(streak, 2, "Skip は streak を加算しないが連続は維持する")
    }

    @MainActor
    func test_currentStreak_todayIsSkipAndYesterdayIsDone_returnsOne() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let habit = makeHabit()
        let records = [
            makeRecord(habit: habit, date: today, status: .skip),
            makeRecord(habit: habit, date: today.advanced(byDays: -1, calendar: calendar), status: .done)
        ]
        let streak = sut.currentStreak(records: records, today: today, calendar: calendar)
        XCTAssertEqual(streak, 1, "今日が Skip でも前日が Done なら連続1日")
    }

    @MainActor
    func test_currentStreak_todayIsUndone_returnsZero() {
        let sut = StreakCalculator()
        let today = makeDate(2026, 5, 7)
        let habit = makeHabit()
        let records = [
            makeRecord(habit: habit, date: today.advanced(byDays: -1, calendar: calendar), status: .done)
        ]
        let streak = sut.currentStreak(records: records, today: today, calendar: calendar)
        XCTAssertEqual(streak, 0, "今日のレコードがなければ連続は 0")
    }

    // MARK: - Helpers

    private func makeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        return calendar.startOfDay(for: calendar.date(from: components)!)
    }

    @MainActor
    private func makeHabit() -> Habit {
        let habit = Habit(name: "テスト習慣", genre: .health, weeklyTargetCount: 5)
        modelContext.insert(habit)
        return habit
    }

    @MainActor
    private func makeRecord(habit: Habit, date: Date, status: RecordStatus) -> DailyRecord {
        let record = DailyRecord(date: calendar.startOfDay(for: date), status: status, habit: habit)
        modelContext.insert(record)
        return record
    }
}
