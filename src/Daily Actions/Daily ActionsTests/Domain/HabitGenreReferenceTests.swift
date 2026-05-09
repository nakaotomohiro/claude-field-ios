import XCTest
import SwiftData
@testable import Daily_Actions

@MainActor
final class HabitGenreReferenceTests: XCTestCase {
    private var modelContainer: ModelContainer!
    private var modelContext: ModelContext!

    override func setUp() async throws {
        try await super.setUp()
        let schema = Schema([Habit.self, DailyRecord.self, CustomGenre.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        modelContext = modelContainer.mainContext
    }

    override func tearDown() {
        modelContext = nil
        modelContainer = nil
        super.tearDown()
    }

    func test_parse_legacyFormat_returnsBuiltin() {
        let reference = HabitGenreReference.parse(rawIdentifier: "health", customLookup: { _ in nil })
        XCTAssertEqual(reference, .builtin(.health), "プレフィックスなし旧形式は builtin として扱う")
    }

    func test_parse_builtinPrefixedFormat_returnsBuiltin() {
        let reference = HabitGenreReference.parse(rawIdentifier: "builtin:study", customLookup: { _ in nil })
        XCTAssertEqual(reference, .builtin(.study))
    }

    func test_parse_customFormat_returnsCustom() {
        let id = UUID()
        let custom = CustomGenre(id: id, name: "投資", colorHex: "#4583E0", iconSystemName: "chart.line.uptrend.xyaxis")
        modelContext.insert(custom)
        try? modelContext.save()

        let reference = HabitGenreReference.parse(
            rawIdentifier: "custom:\(id.uuidString)",
            customLookup: { lookupId in lookupId == id ? custom : nil }
        )
        XCTAssertEqual(reference.displayName, "投資")
        XCTAssertEqual(reference.iconSystemName, "chart.line.uptrend.xyaxis")
        XCTAssertEqual(reference.customId, id)
    }

    func test_parse_customNotFound_fallbackToOther() {
        let reference = HabitGenreReference.parse(
            rawIdentifier: "custom:\(UUID().uuidString)",
            customLookup: { _ in nil }
        )
        XCTAssertEqual(reference, .builtin(.other), "カスタムジャンル削除済みの場合は other にフォールバック")
    }

    func test_rawIdentifier_builtinFormat() {
        XCTAssertEqual(HabitGenreReference.builtin(.health).rawIdentifier, "builtin:health")
    }

    func test_rawIdentifier_customFormat() {
        let id = UUID()
        let reference = HabitGenreReference.custom(id: id, name: "X", colorHex: "#000000", iconSystemName: "tag")
        XCTAssertEqual(reference.rawIdentifier, "custom:\(id.uuidString)")
    }

    func test_parse_invalidGenre_fallbackToOther() {
        let reference = HabitGenreReference.parse(rawIdentifier: "builtin:nonexistent", customLookup: { _ in nil })
        XCTAssertEqual(reference, .builtin(.other))
    }
}
