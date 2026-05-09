import Foundation
import SwiftData

@Model
final class CustomGenre {
    @Attribute(.unique) var id: UUID
    var name: String
    var colorHex: String
    var iconSystemName: String
    var sortOrder: Int
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String,
        iconSystemName: String,
        sortOrder: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.iconSystemName = iconSystemName
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }
}
