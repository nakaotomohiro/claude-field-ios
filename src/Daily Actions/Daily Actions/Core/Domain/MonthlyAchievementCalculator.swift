import Foundation

/// 月間カレンダー（1ヶ月分の日別達成度）を算出する純粋関数群
struct MonthlyAchievementCalculator {
    struct DayCell: Identifiable, Equatable {
        var id: Date { date }
        let date: Date
        let isInTargetMonth: Bool
        let isFuture: Bool
        let isToday: Bool
        let activeHabitCount: Int
        let doneCount: Int
        let skipCount: Int

        var ratio: Double {
            guard activeHabitCount > 0 else { return 0 }
            return min(Double(doneCount) / Double(activeHabitCount), 1.0)
        }

        var hasAnyRecord: Bool {
            doneCount > 0 || skipCount > 0
        }
    }

    struct MonthlyData: Equatable {
        let monthAnchor: Date
        let monthLabel: String
        let weekdayHeaders: [String]
        let weeks: [[DayCell]]
        let totalDoneInMonth: Int
        let totalSkipInMonth: Int
        let bestDayRatio: Double
        let daysWithAnyRecord: Int
    }

    /// `monthAnchor` を含む月の 6×7 グリッド（前後の月のセル含む）を生成
    func compute(
        monthAnchor: Date,
        today: Date,
        weekStartDay: WeekStartDay,
        habits: [Habit],
        records: [DailyRecord],
        calendar baseCalendar: Calendar = .current
    ) -> MonthlyData {
        var calendar = baseCalendar
        calendar.firstWeekday = weekStartDay.calendarFirstWeekday

        let monthStart = calendar.dateInterval(of: .month, for: monthAnchor)?.start
            ?? calendar.startOfDay(for: monthAnchor)

        // グリッドの最初の日（月初を含む週の起点）
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingOffset = (firstWeekday - calendar.firstWeekday + 7) % 7
        let gridStart = calendar.date(byAdding: .day, value: -leadingOffset, to: monthStart) ?? monthStart

        // レコードを日付別に集計（startOfDay 単位）
        var doneByDay: [Date: Int] = [:]
        var skipByDay: [Date: Int] = [:]
        for record in records {
            let day = calendar.startOfDay(for: record.date)
            switch record.status {
            case .done:
                doneByDay[day, default: 0] += 1
            case .skip:
                skipByDay[day, default: 0] += 1
            case .undone:
                break
            }
        }

        let todayStart = calendar.startOfDay(for: today)

        // アクティブ habit 数は「現存する非アーカイブ habit の数」を全日に固定で適用する。
        // 「アプリ登録日や記録開始日に関わらず集計する」ユーザー要望に合わせ、createdAt フィルタは行わない。
        let activeHabitCount = habits.filter { !$0.isArchived }.count

        // 6 行 × 7 列 = 42 日（必要に応じて 5 行で切ることもできるが固定で 6 行に）
        let totalDays = 42
        var cells: [DayCell] = []
        cells.reserveCapacity(totalDays)
        for offset in 0..<totalDays {
            guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else { continue }
            let dayStart = calendar.startOfDay(for: date)
            let isInTargetMonth = calendar.isDate(dayStart, equalTo: monthStart, toGranularity: .month)
            let isFuture = dayStart > todayStart

            let doneCount = doneByDay[dayStart] ?? 0
            let skipCount = skipByDay[dayStart] ?? 0

            cells.append(DayCell(
                date: dayStart,
                isInTargetMonth: isInTargetMonth,
                isFuture: isFuture,
                isToday: calendar.isDate(dayStart, inSameDayAs: todayStart),
                activeHabitCount: activeHabitCount,
                doneCount: doneCount,
                skipCount: skipCount
            ))
        }

        // 6 行に分割
        var weeks: [[DayCell]] = []
        for week in 0..<6 {
            let start = week * 7
            let end = start + 7
            weeks.append(Array(cells[start..<end]))
        }

        // 月全体の集計（当月内のみ）
        let inMonth = cells.filter { $0.isInTargetMonth }
        let totalDone = inMonth.reduce(0) { $0 + $1.doneCount }
        let totalSkip = inMonth.reduce(0) { $0 + $1.skipCount }
        let bestRatio = inMonth.map(\.ratio).max() ?? 0
        let activeDays = inMonth.filter { $0.hasAnyRecord }.count

        return MonthlyData(
            monthAnchor: monthStart,
            monthLabel: Self.monthLabel(for: monthStart, calendar: calendar),
            weekdayHeaders: weekStartDay.orderedWeekdayShortNames,
            weeks: weeks,
            totalDoneInMonth: totalDone,
            totalSkipInMonth: totalSkip,
            bestDayRatio: bestRatio,
            daysWithAnyRecord: activeDays
        )
    }

    static func monthLabel(for date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: date)
    }
}
