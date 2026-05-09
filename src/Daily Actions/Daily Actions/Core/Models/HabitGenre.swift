import Foundation

enum HabitGenre: String, Codable, CaseIterable, Identifiable, Hashable {
    case health
    case study
    case work
    case hobby
    case lifestyle
    case other

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .health: "健康"
        case .study: "学習"
        case .work: "仕事"
        case .hobby: "趣味"
        case .lifestyle: "生活"
        case .other: "その他"
        }
    }

    var iconSystemName: String {
        switch self {
        case .health: "heart.fill"
        case .study: "book.fill"
        case .work: "briefcase.fill"
        case .hobby: "guitars.fill"
        case .lifestyle: "house.fill"
        case .other: "circle.fill"
        }
    }
}
