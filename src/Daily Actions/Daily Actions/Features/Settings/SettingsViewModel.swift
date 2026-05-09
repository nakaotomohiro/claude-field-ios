import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    var settings: UserSettings
    var isShowingPaywall = false
    private(set) var errorMessage: String?

    private let settingsRepository: UserSettingsRepositoryProtocol
    private let notificationService: NotificationServiceProtocol
    private let entitlementService: EntitlementServiceProtocol

    init(
        settingsRepository: UserSettingsRepositoryProtocol,
        notificationService: NotificationServiceProtocol,
        entitlementService: EntitlementServiceProtocol
    ) {
        self.settingsRepository = settingsRepository
        self.notificationService = notificationService
        self.entitlementService = entitlementService
        self.settings = settingsRepository.load()
    }

    var currentPlan: EntitlementStatus.Plan { entitlementService.current.plan }
    var isPremium: Bool { entitlementService.current.isPremium }

    #if DEBUG
    func setDebugPlan(_ plan: EntitlementStatus.Plan) {
        entitlementService.setDebugPlan(plan)
    }
    #endif

    func reload() {
        settings = settingsRepository.load()
    }

    func updateWeekStartDay(_ day: WeekStartDay) {
        settings.weekStartDay = day
        persist()
    }

    func updateSoundEnabled(_ enabled: Bool) {
        settings.isSoundEnabled = enabled
        persist()
    }

    func updateHapticEnabled(_ enabled: Bool) {
        settings.isHapticEnabled = enabled
        persist()
    }

    func updateDailyReminder(enabled: Bool) {
        settings.isDailyReminderEnabled = enabled
        persist()

        Task { [weak self] in
            guard let self else { return }
            if enabled {
                let granted = await notificationService.requestAuthorization()
                if granted {
                    do {
                        try await notificationService.scheduleDaily(
                            hour: settings.dailyReminderHour,
                            minute: settings.dailyReminderMinute
                        )
                    } catch {
                        errorMessage = AppError.wrap(error).errorDescription
                    }
                } else {
                    settings.isDailyReminderEnabled = false
                    persist()
                }
            } else {
                await notificationService.cancelDaily()
            }
        }
    }

    func updateReminderTime(hour: Int, minute: Int) {
        settings.dailyReminderHour = hour
        settings.dailyReminderMinute = minute
        persist()
        if settings.isDailyReminderEnabled {
            Task { [weak self] in
                guard let self else { return }
                do {
                    try await notificationService.scheduleDaily(hour: hour, minute: minute)
                } catch {
                    errorMessage = AppError.wrap(error).errorDescription
                }
            }
        }
    }

    func resetOnboarding() {
        settings.hasCompletedOnboarding = false
        persist()
    }

    func dismissError() {
        errorMessage = nil
    }

    private func persist() {
        settingsRepository.save(settings)
    }
}
