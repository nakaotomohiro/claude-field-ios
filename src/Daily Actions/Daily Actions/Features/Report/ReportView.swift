import SwiftUI

struct ReportView: View {
    @Bindable var viewModel: ReportViewModel
    @Environment(\.container) private var container

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("レポート種別", selection: $viewModel.selectedTab) {
                    ForEach(ReportViewModel.Tab.allCases) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(Spacing.lg)

                ScrollView {
                    switch viewModel.selectedTab {
                    case .weekly:
                        weeklyContent
                    case .monthly:
                        monthlyContent
                    case .overall:
                        overallContent
                    }
                }

                BannerAdContainer()
            }
            .navigationTitle("レポート")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        shareCurrent()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("共有")
                }
            }
            .onAppear { viewModel.load() }
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $viewModel.isShowingPaywallForPastMonth) {
                if let container {
                    PaywallView(
                        viewModel: PaywallViewModel(
                            entitlementService: container.entitlementService,
                            promotionMessage: "Premium にアップグレードすると、過去の月のレポートも閲覧できます"
                        )
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var monthlyContent: some View {
        if let data = viewModel.monthlyData {
            VStack(spacing: Spacing.lg) {
                if !viewModel.isPremium {
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.tint)
                        Text("無料版では当月のみ表示しています。Premium で過去の月も閲覧できます")
                            .font(.footnote)
                    }
                    .padding(Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: CornerRadius.card))
                }
                MonthlyCalendarView(
                    data: data,
                    canMoveToPreviousMonth: viewModel.canMoveToPreviousMonth || !viewModel.isPremium,
                    canMoveToNextMonth: viewModel.canMoveToNextMonth,
                    onPrevious: { viewModel.moveToPreviousMonth() },
                    onNext: { viewModel.moveToNextMonth() }
                )
            }
            .padding(Spacing.lg)
        } else {
            ProgressView().padding()
        }
    }

    @ViewBuilder
    private var weeklyContent: some View {
        if let report = viewModel.weeklyReport {
            VStack(spacing: Spacing.lg) {
                summaryCard(
                    title: "今週の達成率",
                    value: percent(report.overallRatio),
                    subtitle: "週起点 〜 本日までの集計   ・   \(previousComparison(report.overallRatio, report.previousOverallRatio))"
                )

                if report.progresses.isEmpty {
                    EmptyStateView(
                        systemImage: "chart.bar",
                        title: "まだ記録がありません",
                        message: "アクションタブから習慣を登録して記録を始めましょう"
                    )
                } else {
                    VStack(spacing: Spacing.md) {
                        ForEach(report.progresses) { progress in
                            WeeklyProgressBar(progress: progress)
                        }
                    }
                }
            }
            .padding(Spacing.lg)
        } else {
            ProgressView().padding()
        }
    }

    @ViewBuilder
    private var overallContent: some View {
        if let report = viewModel.overallReport {
            VStack(spacing: Spacing.lg) {
                if !viewModel.isPremium {
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.tint)
                        Text("無料版では直近1週間のデータのみ表示しています。Premium で全期間のレポートを参照できます。")
                            .font(.footnote)
                    }
                    .padding(Spacing.md)
                    .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: CornerRadius.card))
                }

                summaryCard(
                    title: "累計 Done 数",
                    value: "\(report.totalDoneCount) 回",
                    subtitle: "最長連続: \(report.longestStreakAcrossHabits) 日"
                )

                summaryCard(
                    title: "今週の達成率",
                    value: percent(report.currentWeekRatio),
                    subtitle: "全体（今週ベース）"
                )

                if !report.perGenreCounts.isEmpty {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("ジャンル別の Done 数")
                            .font(.headline)
                        ForEach(report.perGenreCounts) { entry in
                            HStack {
                                Image(systemName: entry.reference.iconSystemName)
                                    .foregroundStyle(entry.reference.color)
                                Text(entry.reference.displayName)
                                Spacer()
                                Text("\(entry.count) 回")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(Spacing.md)
                    .background(Color.gray.opacity(0.06), in: RoundedRectangle(cornerRadius: CornerRadius.card))
                }
            }
            .padding(Spacing.lg)
        } else {
            ProgressView().padding()
        }
    }

    private func summaryCard(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(LinearGradient(
                    colors: [Color.accentColor, Color.accentColor.opacity(0.6)],
                    startPoint: .top, endPoint: .bottom
                ))
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.lg)
        .background(AppGradient.heroBackground)
        .appCardStyle()
    }

    private func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    private func previousComparison(_ current: Double, _ previous: Double) -> String {
        let delta = current - previous
        let sign = delta >= 0 ? "+" : ""
        return "先週比 \(sign)\(Int((delta * 100).rounded())) pt"
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }

    @MainActor
    private func shareCurrent() {
        switch viewModel.selectedTab {
        case .weekly:
            if let report = viewModel.weeklyReport,
               let image = render(WeeklyShareCard(report: report)) {
                viewModel.presentShare(image)
            }
        case .monthly:
            if let data = viewModel.monthlyData,
               let image = render(MonthlyShareCard(data: data)) {
                viewModel.presentShare(image)
            }
        case .overall:
            if let report = viewModel.overallReport,
               let image = render(OverallShareCard(report: report)) {
                viewModel.presentShare(image)
            }
        }
    }

    @MainActor
    private func render<Content: View>(_ view: Content) -> UIImage? {
        let renderer = ImageRenderer(content: view.frame(width: 360))
        let scale = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .screen.scale ?? 2.0
        renderer.scale = scale
        return renderer.uiImage
    }
}

private struct WeeklyProgressBar: View {
    let progress: WeeklyProgressCalculator.HabitProgress

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: progress.genreReference.iconSystemName)
                    .font(.caption)
                    .foregroundStyle(progress.genreReference.color)
                Text(progress.habitName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                if progress.state == .achieved {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                Text("\(progress.doneCount) / \(progress.targetCount)")
                    .font(.system(.subheadline, design: .rounded))
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(progress.state == .achieved ? Color.green : .primary)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.gray.opacity(0.15))
                    if progress.doneCount > 0 {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(barFill)
                            .frame(width: max(geometry.size.width * progress.ratio, 6))
                    }
                }
            }
            .frame(height: 10)
            statusText
        }
        .padding(.vertical, Spacing.xs)
    }

    @ViewBuilder
    private var statusText: some View {
        switch progress.state {
        case .notStarted:
            Text("今週はまだ記録がありません")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .inProgress:
            Text("あと \(progress.remaining) 回で今週目標達成")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .achieved:
            Text("今週の目標を達成しました 🎉")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.green)
        }
    }

    private var barFill: LinearGradient {
        LinearGradient(
            colors: progress.state == .achieved
                ? [Color.green, Color.green.opacity(0.7)]
                : [progress.genreReference.color, progress.genreReference.color.opacity(0.6)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

private struct WeeklyShareCard: View {
    let report: WeeklyReport

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Daily Actions")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("今週の達成率")
                .font(.subheadline)
            Text("\(Int((report.overallRatio * 100).rounded()))%")
                .font(.system(size: 56, weight: .bold))
            Divider()
            ForEach(report.progresses) { p in
                HStack {
                    Image(systemName: p.genreReference.iconSystemName).foregroundStyle(p.genreReference.color)
                    Text(p.habitName).font(.caption)
                    Spacer()
                    Text("\(p.doneCount)/\(p.targetCount)").font(.caption)
                }
            }
        }
        .padding(Spacing.xl)
        .background(Color.white)
    }
}

private struct OverallShareCard: View {
    let report: OverallReport

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Daily Actions")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("これまでの記録")
                .font(.subheadline)
            HStack(alignment: .firstTextBaseline) {
                Text("\(report.totalDoneCount)")
                    .font(.system(size: 56, weight: .bold))
                Text("回 達成").font(.subheadline)
            }
            Text("最長連続: \(report.longestStreakAcrossHabits) 日")
                .font(.caption)
        }
        .padding(Spacing.xl)
        .background(Color.white)
    }
}

private struct MonthlyShareCard: View {
    let data: MonthlyAchievementCalculator.MonthlyData

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Daily Actions")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(data.monthLabel)
                .font(.title2)
                .fontWeight(.bold)
            HStack(spacing: Spacing.lg) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(data.totalDoneInMonth)")
                        .font(.system(size: 36, weight: .bold))
                    Text("達成回数").font(.caption2).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(data.daysWithAnyRecord)")
                        .font(.system(size: 36, weight: .bold))
                    Text("活動日数").font(.caption2).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Int((data.bestDayRatio * 100).rounded()))%")
                        .font(.system(size: 36, weight: .bold))
                    Text("ベスト日").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(Spacing.xl)
        .background(Color.white)
    }
}
