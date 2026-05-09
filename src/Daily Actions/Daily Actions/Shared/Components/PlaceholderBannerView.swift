import SwiftUI

/// AdMob 統合前に表示するダミーのバナー領域
struct PlaceholderBannerView: View {
    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                Text("Sponsored")
                    .font(.caption2)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(.secondary)
            Text("AdMob 統合後にここへ広告が表示されます")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(Color.gray.opacity(0.12))
        .overlay(
            Rectangle()
                .stroke(Color.gray.opacity(0.25), lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("広告プレースホルダ")
    }
}

#Preview {
    PlaceholderBannerView()
}
