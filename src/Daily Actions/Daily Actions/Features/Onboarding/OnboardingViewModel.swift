import Foundation
import Observation
import AppTrackingTransparency

@MainActor
@Observable
final class OnboardingViewModel {
    var currentPage: Int = 0
    let totalPages: Int = 3

    private let settingsRepository: UserSettingsRepositoryProtocol
    private let onComplete: () -> Void

    init(settingsRepository: UserSettingsRepositoryProtocol, onComplete: @escaping () -> Void) {
        self.settingsRepository = settingsRepository
        self.onComplete = onComplete
    }

    func next() {
        if currentPage < totalPages - 1 {
            currentPage += 1
        } else {
            complete()
        }
    }

    func skipAll() {
        complete()
    }

    private func complete() {
        var settings = settingsRepository.load()
        settings.hasCompletedOnboarding = true
        settingsRepository.save(settings)

        // ATT プロンプトを Onboarding 完了後に表示。
        // Apple の推奨は「ユーザーがアプリを十分理解した後」。Onboarding 直後がそのタイミング。
        // ATT 完了を待ってから画面遷移することで、画面遷移とプロンプト表示の競合を避ける。
        Task { [weak self] in
            guard let self else { return }
            await requestTrackingAuthorizationIfNeeded()
            onComplete()
        }
    }

    private func requestTrackingAuthorizationIfNeeded() async {
        // iOS 標準の状態を信頼する。
        // 一度ユーザーが応答した場合（authorized/denied/restricted）、
        // OS が自動でリクエストを抑止するため再表示はされない。
        if #available(iOS 14.5, *) {
            guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else {
                // 再表示したい場合はアプリを削除→再インストール、または iOS の
                // 「設定 → プライバシーとセキュリティ → トラッキング」 で個別アプリの状態を変更
                return
            }
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        // 互換のため hasShownATTPrompt フラグは更新するが、判定には使わなくなった。
        var settings = settingsRepository.load()
        settings.hasShownATTPrompt = true
        settingsRepository.save(settings)
    }

    var isLastPage: Bool { currentPage == totalPages - 1 }
}
