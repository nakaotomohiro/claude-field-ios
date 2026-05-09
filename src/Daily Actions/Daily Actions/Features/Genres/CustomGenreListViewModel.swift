import Foundation
import Observation

@MainActor
@Observable
final class CustomGenreListViewModel {
    private(set) var genres: [CustomGenre] = []
    private(set) var errorMessage: String?
    var isShowingForm = false
    var editingGenreId: UUID?

    private let customGenreService: CustomGenreServiceProtocol

    init(customGenreService: CustomGenreServiceProtocol) {
        self.customGenreService = customGenreService
    }

    func load() {
        do {
            genres = try customGenreService.fetchAll()
            errorMessage = nil
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func requestNew() {
        editingGenreId = nil
        isShowingForm = true
    }

    func requestEdit(id: UUID) {
        editingGenreId = id
        isShowingForm = true
    }

    func delete(id: UUID) {
        do {
            try customGenreService.delete(id: id)
            load()
        } catch {
            errorMessage = AppError.wrap(error).errorDescription
        }
    }

    func dismissError() {
        errorMessage = nil
    }
}
