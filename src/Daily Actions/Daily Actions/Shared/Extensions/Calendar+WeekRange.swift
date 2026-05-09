import Foundation

extension Calendar {
    /// 指定された週起点を反映した Calendar を返す
    static func makeAppCalendar(weekStartDay: WeekStartDay) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = weekStartDay.calendarFirstWeekday
        return calendar
    }

    /// `date` を含む週の `[start, end)` 範囲を返す
    /// - end は週の翌日 00:00（半開区間）
    func weekRange(for date: Date) -> Range<Date> {
        let start = startOfWeek(for: date)
        let end = self.date(byAdding: .day, value: 7, to: start) ?? start
        return start..<end
    }

    /// 指定日を含む週の開始日（00:00）
    func startOfWeek(for date: Date) -> Date {
        let normalized = startOfDay(for: date)
        let weekday = component(.weekday, from: normalized)
        let diff = (weekday - firstWeekday + 7) % 7
        return self.date(byAdding: .day, value: -diff, to: normalized) ?? normalized
    }

    /// `date` の前日 00:00
    func previousDay(of date: Date) -> Date {
        self.date(byAdding: .day, value: -1, to: startOfDay(for: date)) ?? date
    }
}
