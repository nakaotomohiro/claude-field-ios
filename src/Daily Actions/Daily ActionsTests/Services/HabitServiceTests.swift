import XCTest
import SwiftData
@testable import Daily_Actions

@MainActor
final class HabitServiceTests: XCTestCase {
    private var modelContainer: ModelContainer!
    private var modelContext: ModelContext!
    private var habitRepository: HabitRepository!
    private var recordRepository: DailyRecordRepository!
    private var customGenreRepository: CustomGenreRepository!
    private var customGenreService: CustomGenreService!
    private var entitlementService: MockEntitlementService!
    private var sut: HabitService!

    override func setUp() async throws {
        try await super.setUp()
        let schema = Schema([Habit.self, DailyRecord.self, CustomGenre.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = modelContainer.mainContext

        habitRepository = HabitRepository(modelContext: modelContext)
        recordRepository = DailyRecordRepository(modelContext: modelContext)
        customGenreRepository = CustomGenreRepository(modelContext: modelContext)
        customGenreService = CustomGenreService(repository: customGenreRepository)
        entitlementService = MockEntitlementService()
        sut = HabitService(
            habitRepository: habitRepository,
            recordRepository: recordRepository,
            entitlementService: entitlementService,
            customGenreService: customGenreService
        )
    }

    override func tearDown() {
        sut = nil
        entitlementService = nil
        customGenreService = nil
        customGenreRepository = nil
        habitRepository = nil
        recordRepository = nil
        modelContext = nil
        modelContainer = nil
        super.tearDown()
    }

    func test_create_validData_returnsHabit() throws {
        let data = CreateHabitData(name: "ランニング", genre: .health, estimatedMinutes: 30, weeklyTargetCount: 3)
        let habit = try sut.create(data)
        XCTAssertEqual(habit.name, "ランニング")
        XCTAssertEqual(habit.genre, .health)
        XCTAssertEqual(habit.weeklyTargetCount, 3)
    }

    func test_create_emptyName_throwsValidation() {
        let data = CreateHabitData(name: "  ", genre: .health, estimatedMinutes: nil, weeklyTargetCount: 3)
        XCTAssertThrowsError(try sut.create(data)) { error in
            guard case AppError.validation(let field, _) = error as? AppError ?? .unknown(message: "") else {
                XCTFail("validation エラーが投げられるべき")
                return
            }
            XCTAssertEqual(field, "name")
        }
    }

    func test_create_freeUserAtLimit_throwsFreeLimitExceeded() throws {
        entitlementService.statusValue = .free
        for index in 0..<HabitLimits.freePlanMaximum {
            _ = try sut.create(CreateHabitData(name: "Habit\(index)", genre: .health, estimatedMinutes: nil, weeklyTargetCount: 1))
        }

        XCTAssertThrowsError(try sut.create(CreateHabitData(name: "Over", genre: .health, estimatedMinutes: nil, weeklyTargetCount: 1))) { error in
            guard case AppError.freeLimitExceeded(let limit) = error as? AppError ?? .unknown(message: "") else {
                XCTFail("freeLimitExceeded エラーが投げられるべき")
                return
            }
            XCTAssertEqual(limit, HabitLimits.freePlanMaximum)
        }
    }

    func test_create_premiumUser_unlimited() throws {
        entitlementService.statusValue = EntitlementStatus(plan: .premiumYearly, isActive: true, expirationDate: nil, lastVerifiedAt: .now)
        for index in 0..<10 {
            _ = try sut.create(CreateHabitData(name: "Habit\(index)", genre: .health, estimatedMinutes: nil, weeklyTargetCount: 1))
        }
        let count = try habitRepository.count(includeArchived: false)
        XCTAssertEqual(count, 10)
    }

    func test_create_invalidWeeklyTarget_throwsValidation() {
        let data = CreateHabitData(name: "ランニング", genre: .health, estimatedMinutes: nil, weeklyTargetCount: 8)
        XCTAssertThrowsError(try sut.create(data))
    }
}

// MARK: - Mock

@MainActor
private final class MockEntitlementService: EntitlementServiceProtocol {
    var statusValue: EntitlementStatus = .free
    var current: EntitlementStatus { statusValue }

    func refresh() async {}
    func purchase(plan: EntitlementStatus.Plan) async throws {}
    func restore() async throws {}
    func setDebugPlan(_ plan: EntitlementStatus.Plan) {}
}
