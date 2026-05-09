import Foundation

@MainActor
final class CustomGenreService: CustomGenreServiceProtocol {
    private let repository: CustomGenreRepositoryProtocol

    init(repository: CustomGenreRepositoryProtocol) {
        self.repository = repository
    }

    func fetchAll() throws -> [CustomGenre] {
        try repository.findAll()
    }

    func create(_ data: CreateCustomGenreData) throws -> CustomGenre {
        try Self.validate(name: data.name)
        let nextSortOrder = (try repository.findAll().map(\.sortOrder).max() ?? -1) + 1
        let genre = CustomGenre(
            name: data.name.trimmingCharacters(in: .whitespacesAndNewlines),
            colorHex: data.colorHex,
            iconSystemName: data.iconSystemName,
            sortOrder: nextSortOrder
        )
        try repository.insert(genre)
        return genre
    }

    func update(_ data: UpdateCustomGenreData) throws {
        try Self.validate(name: data.name)
        guard let genre = try repository.findById(data.id) else {
            throw AppError.unknown(message: "ジャンルが見つかりません")
        }
        genre.name = data.name.trimmingCharacters(in: .whitespacesAndNewlines)
        genre.colorHex = data.colorHex
        genre.iconSystemName = data.iconSystemName
        try repository.update(genre)
    }

    func delete(id: UUID) throws {
        try repository.delete(id: id)
    }

    func customLookup() -> (UUID) -> CustomGenre? {
        // クロージャ内で repository へのアクセスがメインアクター隔離なので、呼び出し側もメインアクターから実行される必要がある
        return { [repository] id in
            (try? repository.findById(id))
        }
    }

    func allReferences() throws -> [HabitGenreReference] {
        let builtins = HabitGenre.allCases.map { HabitGenreReference.builtin($0) }
        let customs = try repository.findAll().map { genre -> HabitGenreReference in
            .custom(id: genre.id, name: genre.name, colorHex: genre.colorHex, iconSystemName: genre.iconSystemName)
        }
        return builtins + customs
    }

    private static func validate(name: String) throws {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw AppError.validation(field: "name", message: "ジャンル名を入力してください")
        }
        guard trimmed.count <= 20 else {
            throw AppError.validation(field: "name", message: "ジャンル名は20文字以内で入力してください")
        }
    }
}
