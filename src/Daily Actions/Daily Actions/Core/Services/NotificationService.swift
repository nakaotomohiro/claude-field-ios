import Foundation
import UserNotifications

@MainActor
final class NotificationService: NotificationServiceProtocol {
    private let identifier = "DailyActions.DailyReminder"
    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func scheduleDaily(hour: Int, minute: Int) async throws {
        await cancelDaily()

        let content = UNMutableNotificationContent()
        content.title = "今日の習慣を記録しましょう"
        content.body = "アプリを開いて達成をチェック"
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        do {
            try await center.add(request)
        } catch {
            throw AppError.unknown(message: error.localizedDescription)
        }
    }

    func cancelDaily() async {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
