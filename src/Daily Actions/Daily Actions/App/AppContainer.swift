import Foundation
import SwiftData

@MainActor
final class AppContainer {
    let habitService: HabitServiceProtocol
    let recordService: RecordServiceProtocol
    let reportService: ReportServiceProtocol
    let feedbackService: FeedbackServiceProtocol
    let entitlementService: EntitlementServiceProtocol
    let adService: AdServiceProtocol
    let notificationService: NotificationServiceProtocol
    let shareService: ShareServiceProtocol
    let customGenreService: CustomGenreServiceProtocol
    let paywallPromptManager: PaywallPromptManagerProtocol
    let settingsRepository: UserSettingsRepositoryProtocol

    init(
        habitService: HabitServiceProtocol,
        recordService: RecordServiceProtocol,
        reportService: ReportServiceProtocol,
        feedbackService: FeedbackServiceProtocol,
        entitlementService: EntitlementServiceProtocol,
        adService: AdServiceProtocol,
        notificationService: NotificationServiceProtocol,
        shareService: ShareServiceProtocol,
        customGenreService: CustomGenreServiceProtocol,
        paywallPromptManager: PaywallPromptManagerProtocol,
        settingsRepository: UserSettingsRepositoryProtocol
    ) {
        self.habitService = habitService
        self.recordService = recordService
        self.reportService = reportService
        self.feedbackService = feedbackService
        self.entitlementService = entitlementService
        self.adService = adService
        self.notificationService = notificationService
        self.shareService = shareService
        self.customGenreService = customGenreService
        self.paywallPromptManager = paywallPromptManager
        self.settingsRepository = settingsRepository
    }

    static func makeProduction(modelContext: ModelContext) -> AppContainer {
        let settingsRepository = UserSettingsRepository()
        let entitlementRepository = EntitlementRepository()
        let habitRepository = HabitRepository(modelContext: modelContext)
        let recordRepository = DailyRecordRepository(modelContext: modelContext)
        let customGenreRepository = CustomGenreRepository(modelContext: modelContext)

        let entitlementService = EntitlementService(repository: entitlementRepository)
        let customGenreService = CustomGenreService(repository: customGenreRepository)
        let habitService = HabitService(
            habitRepository: habitRepository,
            recordRepository: recordRepository,
            entitlementService: entitlementService,
            customGenreService: customGenreService
        )
        let recordService = RecordService(
            habitRepository: habitRepository,
            recordRepository: recordRepository,
            settingsRepository: settingsRepository
        )
        let reportService = ReportService(
            habitRepository: habitRepository,
            recordRepository: recordRepository,
            settingsRepository: settingsRepository,
            customGenreService: customGenreService
        )
        let feedbackService = FeedbackService(settingsRepository: settingsRepository)
        let adService = AdService(entitlementService: entitlementService)
        let notificationService = NotificationService()
        let shareService = ShareService()
        let paywallPromptManager = PaywallPromptManager(entitlementService: entitlementService)

        return AppContainer(
            habitService: habitService,
            recordService: recordService,
            reportService: reportService,
            feedbackService: feedbackService,
            entitlementService: entitlementService,
            adService: adService,
            notificationService: notificationService,
            shareService: shareService,
            customGenreService: customGenreService,
            paywallPromptManager: paywallPromptManager,
            settingsRepository: settingsRepository
        )
    }
}
