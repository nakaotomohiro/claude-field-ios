import XCTest
import SwiftData
@testable import Daily_Actions

@MainActor
final class MonthlyAchievementCalculatorTests: XCTestCase {
    private var calendar: Calendar!
    private var modelContainer: ModelContainer!
    private var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        cal.firstWeekday = 1
        calendar = cal

        let schema = Schema([Habit.self, DailyRecord.self, CustomGenre.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = modelContainer.mainContext
    }

    override func tearDown() {
        modelContext = nil
        modelContainer = nil
        calendar = nil
        super.tearDown()
    }

    func test_compute_emptyHabits_returnsAllZeroCells() {
        let sut = MonthlyAchievementCalculator()
        let monthAnchor = makeDate(2026, 5, 1)
        let today = makeDate(2026, 5, 15)

        let data = sut.compute(
            monthAnchor: monthAnchor,
            today: today,
            weekStartDay: .sunday,
            habits: [],
            records: [],
            calendar: calendar
        )

        XCTAssertEqual(data.weeks.count, 6, "6 週分のグリッドが生成される")
        XCTAssertEqual(data.weeks.flatMap { $0 }.count, 42, "6×7 = 42 セル")
        XCTAssertEqual(data.totalDoneInMonth, 0)
        XCTAssertEqual(data.daysWithAnyRecord, 0)
    }

    func test_compute_doneRecords_calculatesRatioCorrectly() {
        let sut = MonthlyAchievementCalculator()
        let monthAnchor = makeDate(2026, 5, 1)
        let today = makeDate(2026, 5, 15)

        let habit1 = makeHabit(name: "A", createdAt: makeDate(2026, 4, 1))
        let habit2 = makeHabit(name: "B", createdAt: makeDate(2026, 4, 1))

        let day = makeDate(2026, 5, 10)
        let records = [
            makeRecord(habit: habit1, date: day, status: .done),
            makeRecord(habit: habit2, date: day, status: .done)
        ]

        let data = sut.compute(
            monthAnchor: monthAnchor,
            today: today,
            weekStartDay: .sunday,
            habits: [habit1, habit2],
            records: records,
            calendar: calendar
        )

        let targetCell = data.weeks.flatMap { $0 }.first { calendar.isDate($0.date, inSameDayAs: day) }
        XCTAssertNotNil(targetCell)
        XCTAssertEqual(targetCell?.doneCount, 2)
        XCTAssertEqual(targetCell?.activeHabitCount, 2)
        XCTAssertEqual(targetCell?.ratio, 1.0)
    }

    func test_compute_partialDone_ratioBelowOne() {
        let sut = MonthlyAchievementCalculator()
        let monthAnchor = makeDate(2026, 5, 1)
        let today = makeDate(2026, 5, 15)

        let habits = (0..<4).map { makeHabit(name: "H\($0)", createdAt: makeDate(2026, 4, 1)) }
        let day = makeDate(2026, 5, 10)
        let records = [
            makeRecord(habit: habits[0], date: day, status: .done)
        ]

        let data = sut.compute(
            monthAnchor: monthAnchor,
            today: today,
            weekStartDay: .sunday,
            habits: habits,
            records: records,
            calendar: calendar
        )

        let targetCell = data.weeks.flatMap { $0 }.first { calendar.isDate($0.date, inSameDayAs: day) }
        XCTAssertEqual(targetCell?.doneCount, 1)
        XCTAssertEqual(targetCell?.activeHabitCount, 4)
        XCTAssertEqual(targetCell?.ratio ?? 0, 0.25, accuracy: 0.01)
    }

    func test_compute_futureDay_isMarkedFuture() {
        let sut = MonthlyAchievementCalculator()
        let monthAnchor = makeDate(2026, 5, 1)
        let today = makeDate(2026, 5, 15)

        let data = sut.compute(
            monthAnchor: monthAnchor,
            today: today,
            weekStartDay: .sunday,
            habits: [],
            records: [],
            calendar: calendar
        )

        let futureDay = data.weeks.flatMap { $0 }.first { calendar.isDate($0.date, inSameDayAs: makeDate(2026, 5, 20)) }
        XCTAssertEqual(futureDay?.isFuture, true)
        let pastDay = data.weeks.flatMap { $0 }.first { calendar.isDate($0.date, inSameDayAs: makeDate(2026, 5, 10)) }
        XCTAssertEqual(pastDay?.isFuture, false)
    }

    func test_compute_outOfMonthDays_areMarkedNotInTargetMonth() {
        let sut = MonthlyAchievementCalculator()
        let monthAnchor = makeDate(2026, 5, 1)
        let today = makeDate(2026, 5, 15)

        let data = sut.compute(
            monthAnchor: monthAnchor,
            today: today,
            weekStartDay: .sunday,
            habits: [],
            records: [],
            calendar: calendar
        )

        let inMonthCount = data.weeks.flatMap { $0 }.filter { $0.isInTargetMonth }.count
        XCTAssertEqual(inMonthCount, 31, "5月は31日")
    }

    func test_compute_weekStartDayMonday_headersStartWithMonday() {
        let sut = MonthlyAchievementCalculator()
        let data = sut.compute(
            monthAnchor: makeDate(2026, 5, 1),
            today: makeDate(2026, 5, 15),
            weekStartDay: .monday,
            habits: [],
            records: [],
            calendar: calendar
        )

        XCTAssertEqual(data.weekdayHeaders, ["月", "火", "水", "木", "金", "土", "日"])
    }

    func test_compute_archivedHabit_isExcludedFromActiveCount() {
        let sut = MonthlyAchievementCalculator()
        let active = makeHabit(name: "Active", createdAt: makeDate(2026, 4, 1))
        let archived = makeHabit(name: "Archived", createdAt: makeDate(2026, 4, 1))
        archived.isArchived = true

        let data = sut.compute(
            monthAnchor: makeDate(2026, 5, 1),
            today: makeDate(2026, 5, 15),
            weekStartDay: .sunday,
            habits: [active, archived],
            records: [],
            calendar: calendar
        )

        let cell = data.weeks.flatMap { $0 }.first { calendar.isDate($0.date, inSameDayAs: makeDate(2026, 5, 10)) }
        XCTAssertEqual(cell?.activeHabitCount, 1, "アーカイブ済みは active として数えない")
    }

    // MARK: - Helpers

    private func makeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        return calendar.startOfDay(for: calendar.date(from: components)!)
    }

    @MainActor
    private func makeHabit(name: String, createdAt: Date) -> Habit {
        let habit = Habit(name: name, genre: .health, weeklyTargetCount: 7, createdAt: createdAt)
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
