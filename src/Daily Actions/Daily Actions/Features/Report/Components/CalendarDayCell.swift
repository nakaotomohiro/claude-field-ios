import SwiftUI

struct CalendarDayCell: View {
    let cell: MonthlyAchievementCalculator.DayCell
    let calendar: Calendar

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter
    }()

    var body: some View {
        let dayText = Self.dayFormatter.string(from: cell.date)
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundFill)
            if cell.isToday {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.accentColor, lineWidth: 2)
            }
            VStack(spacing: 2) {
                Text(dayText)
                    .font(.caption)
                    .fontWeight(cell.isToday ? .bold : (cell.isInTargetMonth ? .medium : .regular))
                    .foregroundStyle(textColor)
                if cell.activeHabitCount > 0 && cell.isInTargetMonth && !cell.isFuture {
                    Text("\(cell.doneCount)/\(cell.activeHabitCount)")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(textColor.opacity(0.75))
                        .monospacedDigit()
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel(accessibilityLabel)
    }

    private var backgroundFill: Color {
        if !cell.isInTargetMonth { return Color.gray.opacity(0.04) }
        if cell.isFuture { return Color.gray.opacity(0.06) }
        let ratio = cell.ratio
        if ratio >= 1.0 { return Color.green.opacity(0.85) }
        if ratio >= 0.7 { return Color.accentColor.opacity(0.65) }
        if ratio >= 0.4 { return Color.accentColor.opacity(0.40) }
        if ratio > 0    { return Color.accentColor.opacity(0.20) }
        if cell.skipCount > 0 { return Color.orange.opacity(0.18) }
        return Color.gray.opacity(0.10)
    }

    private var textColor: Color {
        if !cell.isInTargetMonth { return Color.secondary.opacity(0.5) }
        if cell.isFuture { return Color.secondary.opacity(0.6) }
        if cell.ratio >= 0.7 { return .white }
        return .primary
    }

    private var accessibilityLabel: String {
        let day = Self.dayFormatter.string(from: cell.date)
        if !cell.isInTargetMonth { return "\(day)日（前後月）" }
        if cell.isFuture { return "\(day)日（未来）" }
        if cell.activeHabitCount == 0 { return "\(day)日 習慣なし" }
        return "\(day)日 \(cell.doneCount) / \(cell.activeHabitCount) 達成"
    }
}
