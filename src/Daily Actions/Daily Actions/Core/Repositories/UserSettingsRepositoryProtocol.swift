import Foundation

protocol UserSettingsRepositoryProtocol: Sendable {
    func load() -> UserSettings
    func save(_ settings: UserSettings)
}
