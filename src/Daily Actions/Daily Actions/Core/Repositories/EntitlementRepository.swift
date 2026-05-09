import Foundation

/// MVP では Keychain を介さず UserDefaults に保存する簡易実装。
/// 本番運用に向けては Keychain ラッパーへの差し替えが必要（`tasklist.md` 参照）。
final class EntitlementRepository: EntitlementRepositoryProtocol, @unchecked Sendable {
    private let userDefaults: UserDefaults
    private let key = "DailyActions.Entitlement.v1"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let lock = NSLock()

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    func load() -> EntitlementStatus {
        lock.lock()
        defer { lock.unlock() }
        guard
            let data = userDefaults.data(forKey: key),
            let decoded = try? decoder.decode(EntitlementStatus.self, from: data)
        else {
            return .free
        }
        return decoded
    }

    func save(_ status: EntitlementStatus) {
        lock.lock()
        defer { lock.unlock() }
        guard let data = try? encoder.encode(status) else { return }
        userDefaults.set(data, forKey: key)
    }
}
