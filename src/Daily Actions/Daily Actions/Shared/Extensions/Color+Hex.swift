import SwiftUI

extension Color {
    /// "#RRGGBB" / "RRGGBB" / "#AARRGGBB" を Color に変換
    init(hex: String) {
        var trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("#") { trimmed.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: trimmed).scanHexInt64(&value)

        let r, g, b, a: Double
        switch trimmed.count {
        case 6:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        case 8:
            a = Double((value >> 24) & 0xFF) / 255
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
        default:
            r = 0.5; g = 0.5; b = 0.5; a = 1
        }
        self = Color(red: r, green: g, blue: b, opacity: a)
    }
}

enum GenreColorPalette {
    /// カスタムジャンルで選択可能なカラー候補
    static let presets: [String] = [
        "#F55B6B", // 赤系
        "#4583E0", // 青系
        "#9F7BD9", // 紫系
        "#F39E33", // オレンジ系
        "#4DC78C", // 緑系
        "#666673", // グレー系
        "#E66BC2", // ピンク系
        "#3FB1C0"  // ティール系
    ]

    static let presetIcons: [String] = [
        "heart.fill", "book.fill", "briefcase.fill", "guitars.fill",
        "house.fill", "leaf.fill", "figure.run", "fork.knife",
        "moon.stars.fill", "sparkles", "drop.fill", "tag.fill",
        "pencil", "paintbrush.fill", "music.note", "camera.fill"
    ]
}
