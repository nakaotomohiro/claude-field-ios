import Foundation
import SwiftData

@MainActor
final class HabitRepository: HabitRepositoryProtocol {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func findAll(includeArchived: Bool) throws -> [Habit] {
        let descriptor: FetchDescriptor<Habit>
        if includeArchived {
            descriptor = FetchDescriptor<Habit>(
                sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]
            )
        } else {
            descriptor = FetchDescriptor<Habit>(
                predicate: #Predicate { !$0.isArchived },
                sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]
            )
        }
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func findById(_ id: UUID) throws -> Habit? {
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0.id == id }
        )
        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func insert(_ habit: Habit) throws {
        modelContext.insert(habit)
        try save()
    }

    func update(_ habit: Habit) throws {
        habit.updatedAt = .now
        try save()
    }

    func delete(id: UUID) throws {
        guard let habit = try findById(id) else {
            throw AppError.habitNotFound(id: id)
        }
        modelContext.delete(habit)
        try save()
    }

    func updateSortOrders(_ orderedIds: [UUID]) throws {
        for (index, id) in orderedIds.enumerated() {
            guard let habit = try findById(id) else { continue }
            habit.sortOrder = index
            habit.updatedAt = .now
        }
        try save()
    }

    func count(includeArchived: Bool) throws -> Int {
        try findAll(includeArchived: includeArchived).count
    }

    private func save() throws {
        do {
            try modelContext.save()
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }
}
