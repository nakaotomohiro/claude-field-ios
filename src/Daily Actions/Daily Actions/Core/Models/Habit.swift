import Foundation
import SwiftData

@Model
final class Habit {
    @Attribute(.unique) var id: UUID
    var name: String
    var genreRaw: String
    var estimatedMinutes: Int?
    var weeklyTargetCount: Int
    var sortOrder: Int
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \DailyRecord.habit)
    var records: [DailyRecord] = []

    init(
        id: UUID = UUID(),
        name: String,
        genre: HabitGenre,
        estimatedMinutes: Int? = nil,
        weeklyTargetCount: Int,
        sortOrder: Int = 0,
        isArchived: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.genreRaw = genre.rawValue
        self.estimatedMinutes = estimatedMinutes
        self.weeklyTargetCount = weeklyTargetCount
        self.sortOrder = sortOrder
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// 旧 API（builtin のみを扱うレガシー）。新規コードは `genreReference(in:)` を使う。
    var genre: HabitGenre {
        get {
            // builtin:health 形式・素の health 形式の両対応
            let trimmed = genreRaw.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("builtin:") {
                return HabitGenre(rawValue: String(trimmed.dropFirst("builtin:".count))) ?? .other
            }
            return HabitGenre(rawValue: trimmed) ?? .other
        }
        set { genreRaw = "builtin:\(newValue.rawValue)" }
    }

    /// 統一ジャンル参照（builtin / custom）を返す
    func genreReference(customLookup: (UUID) -> CustomGenre?) -> HabitGenreReference {
        HabitGenreReference.parse(rawIdentifier: genreRaw, customLookup: customLookup)
    }
}
