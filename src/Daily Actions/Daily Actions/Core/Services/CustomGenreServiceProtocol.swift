import Foundation

struct CreateCustomGenreData: Equatable {
    var name: String
    var colorHex: String
    var iconSystemName: String
}

struct UpdateCustomGenreData: Equatable {
    var id: UUID
    var name: String
    var colorHex: String
    var iconSystemName: String
}

@MainActor
protocol CustomGenreServiceProtocol: AnyObject {
    func fetchAll() throws -> [CustomGenre]
    func create(_ data: CreateCustomGenreData) throws -> CustomGenre
    func update(_ data: UpdateCustomGenreData) throws
    func delete(id: UUID) throws
    /// CustomGenre 解決のための共有ルックアップ
    func customLookup() -> (UUID) -> CustomGenre?
    /// HabitGenreReference として、組み込みとカスタムの全ジャンルを並べる
    func allReferences() throws -> [HabitGenreReference]
}
