import Foundation
import Observation

@MainActor
@Observable
final class HabitFormViewModel {
    var name: String = ""
    var genreReference: HabitGenreReference = .builtin(.health)
    var hasEstimatedMinutes: Bool = false
    var estimatedMinutes: Int = 30
    var weeklyTargetCount: Int = 7
    private(set) var availableGenres: [HabitGenreReference] = []

    private(set) var errorMessage: String?
    private(set) var isSaving = false
    private(set) var didSave = false

    let isEditing: Bool
    private let editingHabitId: UUID?
    private let habitService: HabitServiceProtocol
    private let entitlementService: EntitlementServiceProtocol
    private let customGenreService: CustomGenreServiceProtocol

    init(
        habitService: HabitServiceProtocol,
        entitlementService: EntitlementServiceProtocol,
        customGenreService: CustomGenreServiceProtocol,
        editingHabitId: UUID? = nil
    ) {
        self.habitService = habitService
        self.entitlementService = entitlementService
        self.customGenreService = customGenreService
        self.editingHabitId = editingHabitId
        self.isEditing = editingHabitId != nil

        loadAvailableGenres()

        if let id = editingHabitId {
            do {
                if let habit = try habitService.fetchAll(includeArchived: true).first(where: { $0.id == id }) {
                    self.name = habit.name
                    self.genreReference = habit.genreReference(customLookup: customGenreService.customLookup())
                    self.hasEstimatedMinutes = habit.estimatedMinutes != nil
                    self.estimatedMinutes = habit.estimatedMinutes ?? 30
                    self.weeklyTargetCount = habit.weeklyTargetCount
                } else {
                    self.errorMessage = AppError.habitNotFound(id: id).errorDescription
                }
            } catch {
                self.errorMessage = AppError.wrap(error).errorDescription
            }
        }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSaving
    }

    func reloadAvailableGenres() {
        loadAvailableGenres()
    }

    private func loadAvailableGenres() {
        do {
            availableGenres = try customGenreService.allReferences()
        } catch {
            availableGenres = HabitGenre.allCases.map { .builtin($0) }
        }
    }

    func save() {
        guard canSave else { return }
        isSaving = true
        errorMessage = nil

        defer { isSaving = false }

        do {
            if let id = editingHabitId {
                let data = UpdateHabitData(
                    id: id,
                    name: name,
                    genreReference: genreReference,
                    estimatedMinutes: hasEstimatedMinutes ? estimatedMinutes : nil,
                    weeklyTargetCount: weeklyTargetCount
                )
                try habitService.update(data)
            } else {
                let data = CreateHabitData(
                    name: name,
                    genreReference: genreReference,
                    estimatedMinutes: hasEstimatedMinutes ? estimatedMinutes : nil,
                    weeklyTargetCount: weeklyTargetCount
                )
                _ = try habitService.create(data)
            }
            didSave = true
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func deleteHabit() {
        guard let id = editingHabitId else { return }
        do {
            try habitService.delete(id: id)
            didSave = true
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }
}
