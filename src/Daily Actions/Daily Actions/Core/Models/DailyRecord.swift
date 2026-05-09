import Foundation
import SwiftData

@Model
final class DailyRecord {
    @Attribute(.unique) var id: UUID
    /// 当日 00:00 にユーザーローカルで正規化された日付
    var date: Date
    var statusRaw: String
    var recordedAt: Date
    var habit: Habit?

    init(
        id: UUID = UUID(),
        date: Date,
        status: RecordStatus,
        recordedAt: Date = .now,
        habit: Habit
    ) {
        self.id = id
        self.date = date
        self.statusRaw = status.rawValue
        self.recordedAt = recordedAt
        self.habit = habit
    }

    var status: RecordStatus {
        get { RecordStatus(rawValue: statusRaw) ?? .undone }
        set { statusRaw = newValue.rawValue }
    }
}
