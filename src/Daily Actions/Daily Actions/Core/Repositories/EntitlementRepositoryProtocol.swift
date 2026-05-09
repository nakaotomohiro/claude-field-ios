import Foundation

protocol EntitlementRepositoryProtocol: Sendable {
    func load() -> EntitlementStatus
    func save(_ status: EntitlementStatus)
}
