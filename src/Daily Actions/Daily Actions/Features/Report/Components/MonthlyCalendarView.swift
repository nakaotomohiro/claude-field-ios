import SwiftUI

struct MonthlyCalendarView: View {
    let data: MonthlyAchievementCalculator.MonthlyData
    let canMoveToPreviousMonth: Bool
    let canMoveToNextMonth: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            header
            weekdayHeader
            grid
            footerSummary
            legend
        }
        .padding(Spacing.lg)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: CornerRadius.card))
    }

    private var header: some View {
        HStack {
            Button {
                onPrevious()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
            }
            .disabled(!canMoveToPreviousMonth)
            .accessibilityLabel("前の月")

            Spacer()
            Text(data.monthLabel)
                .font(.title3)
                .fontWeight(.bold)
            Spacer()

            Button {
                onNext()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title3)
            }
            .disabled(!canMoveToNextMonth)
            .accessibilityLabel("翌の月")
        }
    }

    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 4) {
            ForEach(Array(data.weekdayHeaders.enumerated()), id: \.offset) { _, name in
                Text(name)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(data.weeks.flatMap { $0 })) { cell in
                CalendarDayCell(cell: cell, calendar: .current)
            }
        }
    }

    private var footerSummary: some View {
        HStack(spacing: Spacing.lg) {
            summaryItem(value: "\(data.totalDoneInMonth)", label: "達成回数")
            Divider().frame(height: 24)
            summaryItem(value: "\(data.daysWithAnyRecord)", label: "活動日数")
            Divider().frame(height: 24)
            summaryItem(value: "\(Int((data.bestDayRatio * 100).rounded()))%", label: "ベスト日")
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.vertical, Spacing.xs)
    }

    private func summaryItem(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(.title3, design: .rounded))
                .fontWeight(.bold)
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var legend: some View {
        HStack(spacing: Spacing.sm) {
            Text("達成度")
                .font(.caption2)
                .foregroundStyle(.secondary)
            legendCell(color: Color.gray.opacity(0.10), label: "0")
            legendCell(color: Color.accentColor.opacity(0.20), label: "少")
            legendCell(color: Color.accentColor.opacity(0.40), label: "")
            legendCell(color: Color.accentColor.opacity(0.65), label: "")
            legendCell(color: Color.green.opacity(0.85), label: "完")
            Spacer()
        }
    }

    private func legendCell(color: Color, label: String) -> some View {
        HStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 14, height: 14)
            if !label.isEmpty {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
