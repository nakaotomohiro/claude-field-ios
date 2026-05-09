import Foundation
import SwiftData

@MainActor
final class CustomGenreRepository: CustomGenreRepositoryProtocol {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func findAll() throws -> [CustomGenre] {
        let descriptor = FetchDescriptor<CustomGenre>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]
        )
        do {
            return try modelContext.fetch(descriptor)
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func findById(_ id: UUID) throws -> CustomGenre? {
        let descriptor = FetchDescriptor<CustomGenre>(
            predicate: #Predicate { $0.id == id }
        )
        do {
            return try modelContext.fetch(descriptor).first
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }

    func insert(_ genre: CustomGenre) throws {
        modelContext.insert(genre)
        try save()
    }

    func update(_ genre: CustomGenre) throws {
        try save()
    }

    func delete(id: UUID) throws {
        guard let genre = try findById(id) else {
            return
        }
        modelContext.delete(genre)
        try save()
    }

    private func save() throws {
        do {
            try modelContext.save()
        } catch {
            throw AppError.storage(message: error.localizedDescription)
        }
    }
}
