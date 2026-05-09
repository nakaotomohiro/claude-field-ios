import SwiftUI

extension HabitGenre {
    /// プリセットカラー（Asset Catalog 化は Post-MVP）
    var color: Color {
        switch self {
        case .health: Color(red: 0.96, green: 0.36, blue: 0.42)    // 赤系
        case .study: Color(red: 0.27, green: 0.55, blue: 0.95)     // 青系
        case .work: Color(red: 0.40, green: 0.40, blue: 0.45)      // グレー
        case .hobby: Color(red: 0.95, green: 0.62, blue: 0.20)     // オレンジ
        case .lifestyle: Color(red: 0.30, green: 0.78, blue: 0.55) // グリーン
        case .other: Color(red: 0.60, green: 0.45, blue: 0.85)     // パープル
        }
    }
}
