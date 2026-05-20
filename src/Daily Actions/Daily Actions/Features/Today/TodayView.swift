import SwiftUI

struct TodayView: View {
    @Bindable var viewModel: TodayViewModel
    @Environment(\.container) private var container
    @State private var isReorderMode = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                dateHeader

                // 日付ぶんのページを横に並べ、SwiftUI 標準のページングで指追従スクロール
                TabView(selection: $viewModel.selectedDate) {
                    ForEach(viewModel.availableDates, id: \.self) { date in
                        dayPage(for: date)
                            .tag(date)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .ignoresSafeArea(.container, edges: .horizontal)

                BannerAdContainer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(isReorderMode ? "完了" : "並び替え") {
                        withAnimation {
                            isReorderMode.toggle()
                        }
                    }
                    .accessibilityLabel(isReorderMode ? "並び替えモードを終了" : "並び替えと編集モードを開始")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.requestNewHabit()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("習慣を追加")
                }
            }
            .onAppear { viewModel.loadAll() }
            .onChange(of: viewModel.selectedDate) { _, newDate in
                viewModel.loadDate(newDate)
            }
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $viewModel.isShowingHabitForm) {
                if let container {
                    HabitFormView(
                        viewModel: HabitFormViewModel(
                            habitService: container.habitService,
                            entitlementService: container.entitlementService,
                            customGenreService: container.customGenreService,
                            editingHabitId: viewModel.editingHabitId
                        ),
                        onSaved: { viewModel.loadAll() }
                    )
                }
            }
            .sheet(isPresented: $viewModel.isShowingPaywall) {
                if let container {
                    PaywallView(
                        viewModel: PaywallViewModel(
                            entitlementService: container.entitlementService
                        )
                    )
                }
            }
            .sheet(item: paywallPromptBinding) { reason in
                if let container {
                    PaywallView(
                        viewModel: PaywallViewModel(
                            entitlementService: container.entitlementService,
                            promotionMessage: reason.headline
                        )
                    )
                }
            }
        }
    }

    /// アクションタブ上部の日付ヘッダー（前日 / 当日表示 / 翌日 / 今日に戻る）
    private var dateHeader: some View {
        HStack(spacing: Spacing.md) {
            Button {
                withAnimation { viewModel.moveToPreviousDay() }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("前日")

            VStack(spacing: 2) {
                Text(viewModel.dateLabel)
                    .font(.headline)
                Text(formattedDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !viewModel.isViewingToday {
                    Button {
                        withAnimation { viewModel.resetToToday() }
                    } label: {
                        Text("今日に戻る")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, Spacing.sm)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.15), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            Button {
                withAnimation { viewModel.moveToNextDay() }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }
            .disabled(!viewModel.canMoveToNextDay)
            .accessibilityLabel("翌日")
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.sm)
        .background(.regularMaterial)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    /// 各日付ぶんのページ。`viewModel.habitsByDate[normalize(date)]` を表示する
    @ViewBuilder
    private func dayPage(for date: Date) -> some View {
        let habits = viewModel.habitsByDate[Calendar.current.startOfDay(for: date)] ?? []
        if habits.isEmpty {
            EmptyStateView(
                systemImage: "list.bullet.clipboard",
                title: "習慣がまだありません",
                message: "「+」ボタンから最初の習慣を登録しましょう",
                actionTitle: "習慣を追加",
                action: viewModel.requestNewHabit
            )
        } else {
            habitList(for: date, habits: habits)
        }
    }

    private func habitList(for date: Date, habits: [HabitWithTodayStatus]) -> some View {
        List {
            if let remaining = viewModel.freeLimitRemaining, remaining <= 1 {
                Section {
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: "lock.circle.fill")
                            .foregroundStyle(.tint)
                        Text(remaining == 0
                             ? "無料版の上限に達しました。Premium にアップグレードすると無制限に登録できます"
                             : "無料版で登録できる残り枠は あと \(remaining) 個 です")
                            .font(.footnote)
                    }
                }
                .listRowBackground(Color.clear)
            }
            Section {
                ForEach(habits) { item in
                    if isReorderMode {
                        Button {
                            viewModel.requestEditHabit(id: item.habit.id)
                        } label: {
                            HabitRow(
                                item: item,
                                isInteractive: false,
                                onToggle: {},
                                onSkip: {},
                                onUndone: {},
                                onEdit: { viewModel.requestEditHabit(id: item.habit.id) },
                                onArchive: { viewModel.archive(habitId: item.habit.id) },
                                onDelete: { viewModel.delete(habitId: item.habit.id) }
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        HabitRow(
                            item: item,
                            isInteractive: true,
                            onToggle: { viewModel.toggleDone(habitId: item.habit.id) },
                            onSkip: { viewModel.markSkip(habitId: item.habit.id) },
                            onUndone: { viewModel.markUndone(habitId: item.habit.id) },
                            onEdit: { viewModel.requestEditHabit(id: item.habit.id) },
                            onArchive: { viewModel.archive(habitId: item.habit.id) },
                            onDelete: { viewModel.delete(habitId: item.habit.id) }
                        )
                    }
                }
                .onMove { from, to in
                    var ids = habits.map(\.habit.id)
                    ids.move(fromOffsets: from, toOffset: to)
                    viewModel.reorder(orderedIds: ids)
                }
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.editMode, .constant(isReorderMode ? .active : .inactive))
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M/d(E)"
        return formatter
    }()

    private var formattedDate: String {
        Self.dateFormatter.string(from: viewModel.selectedDate)
    }

    private var paywallPromptBinding: Binding<PaywallPromptReason?> {
        Binding(
            get: { viewModel.paywallPromptReason },
            set: { newValue in
                if newValue == nil { viewModel.dismissPaywallPrompt() }
                else { viewModel.paywallPromptReason = newValue }
            }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }
}

extension PaywallPromptReason: Identifiable {
    public var id: String {
        switch self {
        case .streakOfDones: "streakOfDones"
        case .weeklyAchievement: "weeklyAchievement"
        }
    }

    var headline: String {
        switch self {
        case .streakOfDones:
            return "好調ですね！\nPremium で習慣を無制限に追加して、もっと管理しましょう"
        case .weeklyAchievement:
            return "週目標達成おめでとうございます🎉\nPremium で全期間レポートを振り返れます"
        }
    }
}
