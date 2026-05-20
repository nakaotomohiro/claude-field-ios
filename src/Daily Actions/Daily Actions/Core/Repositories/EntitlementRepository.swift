import Foundation
import Security

/// 課金状態を Keychain に保存・読み出しする本実装。
///
/// - Keychain は iOS 標準の暗号化保管庫。アプリの sandbox 越しに改ざんされにくい
/// - `kSecAttrAccessibleAfterFirstUnlock` を指定し、初回端末アンロック後はバックグラウンド処理でも読み書き可能
/// - iCloud 同期は **行わない**（kSecAttrSynchronizable を付けない）
///   理由: 端末ごとに購入状態を独立管理する方が StoreKit 2 の挙動と整合する
final class EntitlementRepository: EntitlementRepositoryProtocol, @unchecked Sendable {
    private let service: String
    private let account: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(
        service: String = "com.tomohironakao.dailyactions.entitlement",
        account: String = "current"
    ) {
        self.service = service
        self.account = account
    }

    func load() -> EntitlementStatus {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let decoded = try? decoder.decode(EntitlementStatus.self, from: data) else {
            return .free
        }
        return decoded
    }

    func save(_ status: EntitlementStatus) {
        guard let data = try? encoder.encode(status) else { return }

        let query = baseQuery()
        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)

        if updateStatus == errSecItemNotFound {
            // 新規追加
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(addQuery as CFDictionary, nil)
        }
        // updateStatus が errSecSuccess の場合は更新成功
        // それ以外（access denied 等）は無視（次回再試行）
    }

    // MARK: - Private

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}
