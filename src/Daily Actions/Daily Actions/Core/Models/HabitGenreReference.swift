import Foundation
import SwiftUI

/// 組み込みジャンル + ユーザー定義ジャンルの両方を扱う統一参照
enum HabitGenreReference: Hashable {
    case builtin(HabitGenre)
    case custom(id: UUID, name: String, colorHex: String, iconSystemName: String)

    /// `Habit.genreRaw` に書き込む文字列形式
    var rawIdentifier: String {
        switch self {
        case .builtin(let genre): return "builtin:\(genre.rawValue)"
        case .custom(let id, _, _, _): return "custom:\(id.uuidString)"
        }
    }

    var displayName: String {
        switch self {
        case .builtin(let genre): genre.displayName
        case .custom(_, let name, _, _): name
        }
    }

    var iconSystemName: String {
        switch self {
        case .builtin(let genre): genre.iconSystemName
        case .custom(_, _, _, let icon): icon
        }
    }

    var color: Color {
        switch self {
        case .builtin(let genre): genre.color
        case .custom(_, _, let hex, _): Color(hex: hex)
        }
    }

    var colorHex: String {
        switch self {
        case .builtin(let genre): genre.colorHex
        case .custom(_, _, let hex, _): hex
        }
    }

    var customId: UUID? {
        if case .custom(let id, _, _, _) = self { return id }
        return nil
    }

    /// 永続化文字列を `HabitGenreReference` にパースする。
    /// 既存データ（`builtin:` プレフィックスなしの素の `health` 等）にも対応する。
    static func parse(rawIdentifier: String, customLookup: (UUID) -> CustomGenre?) -> HabitGenreReference {
        let trimmed = rawIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("builtin:") {
            let genreRaw = String(trimmed.dropFirst("builtin:".count))
            if let builtin = HabitGenre(rawValue: genreRaw) {
                return .builtin(builtin)
            }
            return .builtin(.other)
        }
        if trimmed.hasPrefix("custom:") {
            let uuidString = String(trimmed.dropFirst("custom:".count))
            if let uuid = UUID(uuidString: uuidString), let genre = customLookup(uuid) {
                return .custom(
                    id: genre.id,
                    name: genre.name,
                    colorHex: genre.colorHex,
                    iconSystemName: genre.iconSystemName
                )
            }
            return .builtin(.other)
        }
        // 旧形式（`health` 等）への前方互換
        if let builtin = HabitGenre(rawValue: trimmed) {
            return .builtin(builtin)
        }
        return .builtin(.other)
    }
}

extension HabitGenre {
    /// HabitGenreReference との互換のため hex も提供
    var colorHex: String {
        switch self {
        case .health:    "#F55B6B"
        case .study:     "#4583E0"
        case .work:      "#666673"
        case .hobby:     "#F39E33"
        case .lifestyle: "#4DC78C"
        case .other:     "#9F7BD9"
        }
    }
}
