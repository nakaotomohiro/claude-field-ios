import SwiftUI

enum AppGradient {
    /// レポートの主要サマリ用の薄いブランド寄りグラデ
    static let heroBackground = LinearGradient(
        colors: [Color.accentColor.opacity(0.18), Color.accentColor.opacity(0.04)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// オンボーディングの背景
    static let onboardingBackground = LinearGradient(
        colors: [Color.accentColor.opacity(0.20), Color.accentColor.opacity(0.02)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// ジャンル色をベースにした薄いカードグラデ
    static func genreCard(_ color: Color) -> LinearGradient {
        LinearGradient(
            colors: [color.opacity(0.18), color.opacity(0.04)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// ステータスに応じたバナーグラデ
    static func achievementBanner(state: WeeklyProgressCalculator.ProgressState, accent: Color) -> LinearGradient {
        switch state {
        case .notStarted:
            return LinearGradient(
                colors: [Color.gray.opacity(0.10), Color.gray.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .inProgress:
            return LinearGradient(
                colors: [accent.opacity(0.20), accent.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .achieved:
            return LinearGradient(
                colors: [Color.green.opacity(0.22), Color.green.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }
}

/// カードに微妙な影とクリッピングを与える共通修飾子
extension View {
    func appCardStyle(cornerRadius: CGFloat = CornerRadius.card) -> some View {
        self
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}
