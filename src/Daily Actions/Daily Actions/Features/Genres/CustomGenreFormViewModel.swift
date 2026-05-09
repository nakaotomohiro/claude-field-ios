import Foundation
import Observation

@MainActor
@Observable
final class CustomGenreFormViewModel {
    var name: String = ""
    var colorHex: String = GenreColorPalette.presets.first ?? "#4DC78C"
    var iconSystemName: String = GenreColorPalette.presetIcons.first ?? "tag.fill"

    private(set) var errorMessage: String?
    private(set) var didSave = false

    let isEditing: Bool
    private let editingGenreId: UUID?
    private let customGenreService: CustomGenreServiceProtocol

    init(customGenreService: CustomGenreServiceProtocol, editingGenreId: UUID? = nil) {
        self.customGenreService = customGenreService
        self.editingGenreId = editingGenreId
        self.isEditing = editingGenreId != nil

        if let id = editingGenreId {
            do {
                if let genre = try customGenreService.fetchAll().first(where: { $0.id == id }) {
                    self.name = genre.name
                    self.colorHex = genre.colorHex
                    self.iconSystemName = genre.iconSystemName
                }
            } catch {
                self.errorMessage = AppError.wrap(error).errorDescription
            }
        }
    }

    var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func save() {
        guard canSave else { return }
        do {
            if let id = editingGenreId {
                let data = UpdateCustomGenreData(
                    id: id,
                    name: name,
                    colorHex: colorHex,
                    iconSystemName: iconSystemName
                )
                try customGenreService.update(data)
            } else {
                let data = CreateCustomGenreData(
                    name: name,
                    colorHex: colorHex,
                    iconSystemName: iconSystemName
                )
                _ = try customGenreService.create(data)
            }
            didSave = true
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }
}
