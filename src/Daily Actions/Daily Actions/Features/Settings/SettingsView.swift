import SwiftUI

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.container) private var container

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Form {
                    planSection
                    customizationSection
                    weekSection
                    feedbackSection
                    notificationSection
                    aboutSection
                    #if DEBUG
                    debugSection
                    #endif
                    Section { Color.clear.frame(height: 50) }   // バナーとの重なり回避
                        .listRowBackground(Color.clear)
                }
                BannerAdContainer()
            }
            .navigationTitle("設定")
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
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
        }
    }

    private var planSection: some View {
        Section("プラン") {
            HStack {
                Text("現在のプラン")
                Spacer()
                Text(viewModel.currentPlan.displayName)
                    .foregroundStyle(.secondary)
            }
            if !viewModel.isPremium {
                Button("Premium にアップグレード") {
                    viewModel.isShowingPaywall = true
                }
            }
        }
    }

    private var customizationSection: some View {
        Section("カスタマイズ") {
            if let container {
                NavigationLink {
                    CustomGenreListView(
                        viewModel: CustomGenreListViewModel(
                            customGenreService: container.customGenreService
                        )
                    )
                } label: {
                    Label("ジャンルを管理", systemImage: "tag")
                }
            }
        }
    }

    private var weekSection: some View {
        Section("週の起点") {
            Picker("週の開始", selection: Binding(
                get: { viewModel.settings.weekStartDay },
                set: { viewModel.updateWeekStartDay($0) }
            )) {
                ForEach(WeekStartDay.allCases) { day in
                    Text(day.displayName).tag(day)
                }
            }
            .pickerStyle(.menu)
        }
    }

    private var feedbackSection: some View {
        Section("フィードバック") {
            Toggle("効果音", isOn: Binding(
                get: { viewModel.settings.isSoundEnabled },
                set: { viewModel.updateSoundEnabled($0) }
            ))
            Toggle("ハプティック", isOn: Binding(
                get: { viewModel.settings.isHapticEnabled },
                set: { viewModel.updateHapticEnabled($0) }
            ))
        }
    }

    private var notificationSection: some View {
        Section("通知") {
            Toggle("デイリーリマインダー", isOn: Binding(
                get: { viewModel.settings.isDailyReminderEnabled },
                set: { viewModel.updateDailyReminder(enabled: $0) }
            ))
            if viewModel.settings.isDailyReminderEnabled {
                DatePicker(
                    "通知時刻",
                    selection: Binding(
                        get: { reminderTimeAsDate },
                        set: { newValue in
                            let calendar = Calendar.current
                            let h = calendar.component(.hour, from: newValue)
                            let m = calendar.component(.minute, from: newValue)
                            viewModel.updateReminderTime(hour: h, minute: m)
                        }
                    ),
                    displayedComponents: .hourAndMinute
                )
            }
        }
    }

    private var aboutSection: some View {
        Section("このアプリ") {
            Button("オンボーディングを再表示") {
                viewModel.resetOnboarding()
            }
            Link(destination: LegalLinks.privacyPolicy) {
                HStack {
                    Label("プライバシーポリシー", systemImage: "hand.raised.fill")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.primary)
            Link(destination: LegalLinks.termsOfService) {
                HStack {
                    Label("利用規約", systemImage: "doc.text.fill")
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(.primary)
            HStack {
                Text("バージョン")
                Spacer()
                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—")
                    .foregroundStyle(.secondary)
            }
        }
    }

    #if DEBUG
    private var debugSection: some View {
        Section("開発者用") {
            Button("Free に切替") {
                viewModel.setDebugPlan(.free)
            }
            Button("Premium 月額に切替") {
                viewModel.setDebugPlan(.premiumMonthly)
            }
            Button("Premium 年額に切替") {
                viewModel.setDebugPlan(.premiumYearly)
            }
        }
    }
    #endif

    private var reminderTimeAsDate: Date {
        var components = DateComponents()
        components.hour = viewModel.settings.dailyReminderHour
        components.minute = viewModel.settings.dailyReminderMinute
        return Calendar.current.date(from: components) ?? .now
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }
}
