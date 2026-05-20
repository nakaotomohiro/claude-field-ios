import SwiftUI

struct OnboardingView: View {
    @Bindable var viewModel: OnboardingViewModel

    private struct Page: Identifiable {
        let id = UUID()
        let title: String
        let body: String
        let systemImage: String
    }

    private let pages: [Page] = [
        .init(title: "最小タップで習慣を記録",
              body: "今日の習慣を1〜2タップで完了。シンプルな操作で、毎日の達成を気持ちよく積み重ねていけます。",
              systemImage: "hand.tap.fill"),
        .init(title: "続いた瞬間を音と振動で楽しむ",
              body: "前日からの連続や週目標の達成で、サウンドとハプティックの演出が変化。",
              systemImage: "waveform"),
        .init(title: "振り返って、続けたくなる",
              body: "週間／全体レポートでがんばりを可視化。SNS にシェアして自分を褒めましょう。",
              systemImage: "chart.bar.xaxis")
    ]

    var body: some View {
        ZStack {
            AppGradient.onboardingBackground.ignoresSafeArea()
            content
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            TabView(selection: $viewModel.currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    onboardingPage(page)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            HStack(spacing: Spacing.sm) {
                ForEach(0..<viewModel.totalPages, id: \.self) { index in
                    Circle()
                        .fill(index == viewModel.currentPage ? Color.accentColor : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.bottom, Spacing.lg)

            VStack(spacing: Spacing.md) {
                Button {
                    viewModel.next()
                } label: {
                    Text(viewModel.isLastPage ? "はじめる" : "次へ")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: CornerRadius.button))
                        .foregroundStyle(.white)
                }

                if !viewModel.isLastPage {
                    Button("スキップ", action: viewModel.skipAll)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, Spacing.xl)
            .padding(.bottom, Spacing.xl)
        }
    }

    private func onboardingPage(_ page: Page) -> some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(systemName: page.systemImage)
                .font(.system(size: 96))
                .foregroundStyle(Color.accentColor)
            Text(page.title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            Text(page.body)
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, Spacing.xl)
            Spacer()
        }
    }
}
