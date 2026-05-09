import Foundation

enum WeekStartDay: Int, Codable, CaseIterable, Identifiable, Hashable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .sunday:    "日曜開始"
        case .monday:    "月曜開始"
        case .tuesday:   "火曜開始"
        case .wednesday: "水曜開始"
        case .thursday:  "木曜開始"
        case .friday:    "金曜開始"
        case .saturday:  "土曜開始"
        }
    }

    /// `Calendar.firstWeekday` に渡す値（Sunday = 1, Monday = 2, ...）
    var calendarFirstWeekday: Int { rawValue }

    /// 短縮表示（カレンダーヘッダー等）
    var shortName: String {
        switch self {
        case .sunday:    "日"
        case .monday:    "月"
        case .tuesday:   "火"
        case .wednesday: "水"
        case .thursday:  "木"
        case .friday:    "金"
        case .saturday:  "土"
        }
    }

    /// この曜日を起点として並んだ 7 日分の短縮名（例: 月曜開始なら ["月","火","水","木","金","土","日"]）
    var orderedWeekdayShortNames: [String] {
        let names = ["日", "月", "火", "水", "木", "金", "土"]
        let startIndex = rawValue - 1
        return (0..<7).map { names[(startIndex + $0) % 7] }
    }
}
