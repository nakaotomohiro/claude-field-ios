import Foundation

protocol CustomGenreRepositoryProtocol: Sendable {
    @MainActor func findAll() throws -> [CustomGenre]
    @MainActor func findById(_ id: UUID) throws -> CustomGenre?
    @MainActor func insert(_ genre: CustomGenre) throws
    @MainActor func update(_ genre: CustomGenre) throws
    @MainActor func delete(id: UUID) throws
}
