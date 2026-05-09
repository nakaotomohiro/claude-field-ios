import Foundation

struct UserSettings: Codable, Equatable {
    var weekStartDay: WeekStartDay
    var isSoundEnabled: Bool
    var isHapticEnabled: Bool
    var isDailyReminderEnabled: Bool
    var dailyReminderHour: Int
    var dailyReminderMinute: Int
    var hasCompletedOnboarding: Bool
    var hasShownATTPrompt: Bool

    static let `default` = UserSettings(
        weekStartDay: .sunday,
        isSoundEnabled: true,
        isHapticEnabled: true,
        isDailyReminderEnabled: false,
        dailyReminderHour: 21,
        dailyReminderMinute: 0,
        hasCompletedOnboarding: false,
        hasShownATTPrompt: false
    )

    var dailyReminderTimeComponents: DateComponents {
        DateComponents(hour: dailyReminderHour, minute: dailyReminderMinute)
    }
}
