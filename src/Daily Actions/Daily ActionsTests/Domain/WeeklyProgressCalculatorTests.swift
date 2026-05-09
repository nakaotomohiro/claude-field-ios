import XCTest
import SwiftData
@testable import Daily_Actions

final class WeeklyProgressCalculatorTests: XCTestCase {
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
    func test_compute_targetReached_returnsRatioOne() {
        let sut = WeeklyProgressCalculator()
        let weekStart = makeDate(2026, 5, 3) // Sunday
        let weekRange = weekStart..<weekStart.advanced(byDays: 7, calendar: calendar)
        let habit = makeHabit(target: 3)
        let records = [
            makeRecord(habit: habit, date: weekStart.advanced(byDays: 1, calendar: calendar), status: .done),
            makeRecord(habit: habit, date: weekStart.advanced(byDays: 2, calendar: calendar), status: .done),
            makeRecord(habit: habit, date: weekStart.advanced(byDays: 3, calendar: calendar), status: .done)
        ]

        let progress = sut.compute(habit: habit, genreReference: .builtin(.health), records: records, weekRange: weekRange, calendar: calendar)

        XCTAssertEqual(progress.doneCount, 3)
        XCTAssertEqual(progress.ratio, 1.0)
        XCTAssertEqual(progress.remaining, 0)
        XCTAssertTrue(progress.isAchieved)
    }

    @MainActor
    func test_compute_overTarget_clipsAtOne() {
        let sut = WeeklyProgressCalculator()
        let weekStart = makeDate(2026, 5, 3)
        let weekRange = weekStart..<weekStart.advanced(byDays: 7, calendar: calendar)
        let habit = makeHabit(target: 2)
        let records = (0..<5).map {
            makeRecord(habit: habit, date: weekStart.advanced(byDays: $0, calendar: calendar), status: .done)
        }

        let progress = sut.compute(habit: habit, genreReference: .builtin(.health), records: records, weekRange: weekRange, calendar: calendar)

        XCTAssertEqual(progress.doneCount, 5)
        XCTAssertEqual(progress.ratio, 1.0, "ratio は 1.0 で頭打ち")
    }

    @MainActor
    func test_compute_skipDoesNotCount() {
        let sut = WeeklyProgressCalculator()
        let weekStart = makeDate(2026, 5, 3)
        let weekRange = weekStart..<weekStart.advanced(byDays: 7, calendar: calendar)
        let habit = makeHabit(target: 5)
        let records = [
            makeRecord(habit: habit, date: weekStart, status: .done),
            makeRecord(habit: habit, date: weekStart.advanced(byDays: 1, calendar: calendar), status: .skip),
            makeRecord(habit: habit, date: weekStart.advanced(byDays: 2, calendar: calendar), status: .done)
        ]

        let progress = sut.compute(habit: habit, genreReference: .builtin(.health), records: records, weekRange: weekRange, calendar: calendar)

        XCTAssertEqual(progress.doneCount, 2, "Skip は doneCount に含まれない")
    }

    @MainActor
    func test_overallRatio_average() {
        let sut = WeeklyProgressCalculator()
        let progresses = [
            WeeklyProgressCalculator.HabitProgress(
                habitId: UUID(), habitName: "A", genreReference: .builtin(.health), doneCount: 3, targetCount: 3
            ),
            WeeklyProgressCalculator.HabitProgress(
                habitId: UUID(), habitName: "B", genreReference: .builtin(.study), doneCount: 1, targetCount: 4
            )
        ]
        // 1.0 と 0.25 の平均 = 0.625
        XCTAssertEqual(sut.overallRatio(progresses), 0.625, accuracy: 0.001)
    }

    @MainActor
    func test_overallRatio_emptyReturnsZero() {
        let sut = WeeklyProgressCalculator()
        XCTAssertEqual(sut.overallRatio([]), 0)
    }

    @MainActor
    func test_progressState_doneZero_isNotStarted() {
        let progress = WeeklyProgressCalculator.HabitProgress(
            habitId: UUID(), habitName: "A", genreReference: .builtin(.health), doneCount: 0, targetCount: 5
        )
        XCTAssertEqual(progress.state, .notStarted)
        XCTAssertFalse(progress.isAchieved)
    }

    @MainActor
    func test_progressState_partial_isInProgress() {
        let progress = WeeklyProgressCalculator.HabitProgress(
            habitId: UUID(), habitName: "A", genreReference: .builtin(.health), doneCount: 2, targetCount: 5
        )
        XCTAssertEqual(progress.state, .inProgress)
        XCTAssertFalse(progress.isAchieved)
    }

    @MainActor
    func test_progressState_atTarget_isAchieved() {
        let progress = WeeklyProgressCalculator.HabitProgress(
            habitId: UUID(), habitName: "A", genreReference: .builtin(.health), doneCount: 5, targetCount: 5
        )
        XCTAssertEqual(progress.state, .achieved)
        XCTAssertTrue(progress.isAchieved)
    }

    @MainActor
    func test_isAchieved_zeroTargetAndZeroDone_returnsFalse() {
        let progress = WeeklyProgressCalculator.HabitProgress(
            habitId: UUID(), habitName: "A", genreReference: .builtin(.health), doneCount: 0, targetCount: 0
        )
        XCTAssertFalse(progress.isAchieved, "target=0 のときは isAchieved が誤って true にならないこと")
        XCTAssertEqual(progress.state, .notStarted)
    }

    // MARK: - 他習慣レコード混入の回帰テスト
    // ReportService が `findInRange(habitId: nil, ...)` で全習慣のレコードを取得し、
    // それを各 habit の compute に渡すユースケースで、誤って他習慣の Done を加算しないこと。

    @MainActor
    func test_compute_otherHabitsDoneNotCounted() {
        let sut = WeeklyProgressCalculator()
        let weekStart = makeDate(2026, 5, 3)
        let weekRange = weekStart..<weekStart.advanced(byDays: 7, calendar: calendar)
        let habitA = makeHabit(target: 7)
        let habitB = makeHabit(target: 7)

        // habitA のみに Done を 2 件記録
        _ = makeRecord(habit: habitA, date: weekStart.advanced(byDays: 1, calendar: calendar), status: .done)
        _ = makeRecord(habit: habitA, date: weekStart.advanced(byDays: 2, calendar: calendar), status: .done)

        // 全 records 集合（実運用と同じく、複数 habit のレコードが混在）
        let allRecords: [DailyRecord] = try! modelContext.fetch(FetchDescriptor<DailyRecord>())

        // habitB について compute → habitB の Done は 0 件のはず
        let progressB = sut.compute(
            habit: habitB,
            genreReference: .builtin(.health),
            records: allRecords,
            weekRange: weekRange,
            calendar: calendar
        )
        XCTAssertEqual(progressB.doneCount, 0, "他習慣 (habitA) の Done を新規習慣 (habitB) にカウントしてはならない")
        XCTAssertEqual(progressB.state, .notStarted)
    }

    @MainActor
    func test_compute_onlyOwnHabitRecordsAreCounted() {
        let sut = WeeklyProgressCalculator()
        let weekStart = makeDate(2026, 5, 3)
        let weekRange = weekStart..<weekStart.advanced(byDays: 7, calendar: calendar)
        let habitA = makeHabit(target: 7)
        let habitB = makeHabit(target: 7)

        _ = makeRecord(habit: habitA, date: weekStart, status: .done)
        _ = makeRecord(habit: habitA, date: weekStart.advanced(byDays: 1, calendar: calendar), status: .done)
        _ = makeRecord(habit: habitB, date: weekStart, status: .done)
        _ = makeRecord(habit: habitB, date: weekStart.advanced(byDays: 2, calendar: calendar), status: .done)
        _ = makeRecord(habit: habitB, date: weekStart.advanced(byDays: 3, calendar: calendar), status: .done)

        let allRecords: [DailyRecord] = try! modelContext.fetch(FetchDescriptor<DailyRecord>())

        let progressA = sut.compute(habit: habitA, genreReference: .builtin(.health), records: allRecords, weekRange: weekRange, calendar: calendar)
        let progressB = sut.compute(habit: habitB, genreReference: .builtin(.study),  records: allRecords, weekRange: weekRange, calendar: calendar)

        XCTAssertEqual(progressA.doneCount, 2, "habitA のみの Done が集計されること")
        XCTAssertEqual(progressB.doneCount, 3, "habitB のみの Done が集計されること")
    }

    // MARK: - Helpers

    private func makeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        return calendar.startOfDay(for: calendar.date(from: components)!)
    }

    @MainActor
    private func makeHabit(target: Int) -> Habit {
        let habit = Habit(name: "テスト", genre: .health, weeklyTargetCount: target)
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
