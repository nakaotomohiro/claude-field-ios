import Foundation

protocol HabitRepositoryProtocol: Sendable {
    @MainActor func findAll(includeArchived: Bool) throws -> [Habit]
    @MainActor func findById(_ id: UUID) throws -> Habit?
    @MainActor func insert(_ habit: Habit) throws
    @MainActor func update(_ habit: Habit) throws
    @MainActor func delete(id: UUID) throws
    @MainActor func updateSortOrders(_ orderedIds: [UUID]) throws
    @MainActor func count(includeArchived: Bool) throws -> Int
}
