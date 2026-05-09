import Foundation

@MainActor
protocol NotificationServiceProtocol: AnyObject {
    func requestAuthorization() async -> Bool
    func scheduleDaily(hour: Int, minute: Int) async throws
    func cancelDaily() async
}
