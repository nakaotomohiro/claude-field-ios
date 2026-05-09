import SwiftUI

struct RootView: View {
    @Environment(\.container) private var container

    var body: some View {
        if let container {
            ContentRouter(container: container)
        } else {
            ProgressView()
        }
    }
}

private struct ContentRouter: View {
    let container: AppContainer
    @State private var settings: UserSettings

    init(container: AppContainer) {
        self.container = container
        _settings = State(initialValue: container.settingsRepository.load())
    }

    var body: some View {
        Group {
            if settings.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView(viewModel: OnboardingViewModel(
                    settingsRepository: container.settingsRepository,
                    onComplete: {
                        // OnboardingViewModel.complete() がすでに settings を保存済み
                        settings = container.settingsRepository.load()
                    }
                ))
            }
        }
    }
}

private struct MainTabView: View {
    @Environment(\.container) private var container

    var body: some View {
        TabView {
            if let container {
                TodayView(
                    viewModel: TodayViewModel(
                        habitService: container.habitService,
                        recordService: container.recordService,
                        feedbackService: container.feedbackService,
                        entitlementService: container.entitlementService,
                        paywallPromptManager: container.paywallPromptManager
                    )
                )
                .tabItem { Label("アクション", systemImage: "checklist") }

                ReportView(
                    viewModel: ReportViewModel(
                        reportService: container.reportService,
                        entitlementService: container.entitlementService,
                        shareService: container.shareService
                    )
                )
                .tabItem { Label("レポート", systemImage: "chart.bar.xaxis") }

                SettingsView(
                    viewModel: SettingsViewModel(
                        settingsRepository: container.settingsRepository,
                        notificationService: container.notificationService,
                        entitlementService: container.entitlementService
                    )
                )
                .tabItem { Label("設定", systemImage: "gearshape") }
            }
        }
    }
}
