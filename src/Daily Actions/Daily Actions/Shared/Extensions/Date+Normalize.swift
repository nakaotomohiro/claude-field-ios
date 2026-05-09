import Foundation

extension Date {
    /// 当日 00:00 にローカルタイムゾーンで丸める
    func normalizedToStartOfDay(calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: self)
    }

    func advanced(byDays days: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: days, to: self) ?? self
    }
}
