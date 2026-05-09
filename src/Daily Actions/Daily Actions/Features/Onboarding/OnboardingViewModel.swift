import Foundation
import Observation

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
        onComplete()
    }

    var isLastPage: Bool { currentPage == totalPages - 1 }
}
