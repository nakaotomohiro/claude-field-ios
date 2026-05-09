import Foundation

final class UserSettingsRepository: UserSettingsRepositoryProtocol, @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let key = "DailyActions.UserSettings.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let lock = NSLock()

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func load() -> UserSettings {
        lock.lock()
        defer { lock.unlock() }
        guard
            let data = userDefaults.data(forKey: key),
            let decoded = try? decoder.decode(UserSettings.self, from: data)
        else {
            return .default
        }
        return decoded
    }

    func save(_ settings: UserSettings) {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? encoder.encode(settings) else { return }
        userDefaults.set(data, forKey: key)
    }
}
