import SwiftUI

struct PaywallView: View {
    @Bindable var viewModel: PaywallViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    header
                    if let promotion = viewModel.promotionMessage {
                        promotionBanner(promotion)
                    }
                    benefits
                    planPicker
                    purchaseButton
                    restoreButton
                    legalLinks
                }
                .padding(Spacing.xl)
            }
            .navigationTitle("Premium")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .onChange(of: viewModel.didPurchase) { _, newValue in
                if newValue { dismiss() }
            }
        }
    }

    private var header: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Premium にアップグレード")
                .font(.title2)
                .fontWeight(.bold)
            Text("習慣化を本気で楽しむために")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func promotionBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: Spacing.sm) {
            Image(systemName: "star.circle.fill")
                .font(.title3)
                .foregroundStyle(.tint)
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.leading)
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: CornerRadius.card))
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("Premium 特典")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                BenefitRow(icon: "infinity", title: "習慣の登録が無制限")
                BenefitRow(icon: "calendar", title: "全期間のレポートを参照")
                BenefitRow(icon: "rectangle.slash", title: "広告非表示")
            }

            Divider()

            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("以下の機能も近日提供予定")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                BenefitRow(icon: "rectangle.stack.badge.play", title: "ホーム画面ウィジェット")
                BenefitRow(icon: "icloud", title: "iCloud 同期")
                BenefitRow(icon: "paintpalette", title: "テーマ・カラー変更")
            }
            .opacity(0.75)
        }
        .padding(Spacing.lg)
        .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: CornerRadius.card))
    }

    private var planPicker: some View {
        VStack(spacing: Spacing.md) {
            PlanCard(
                title: "年額プラン",
                price: "¥4,800 / 年",
                subtitle: "月額換算 ¥400（20% お得）",
                isSelected: viewModel.selectedPlan == .premiumYearly
            ) { viewModel.selectedPlan = .premiumYearly }

            PlanCard(
                title: "月額プラン",
                price: "¥500 / 月",
                subtitle: "気軽に試せる",
                isSelected: viewModel.selectedPlan == .premiumMonthly
            ) { viewModel.selectedPlan = .premiumMonthly }
        }
    }

    private var purchaseButton: some View {
        Button {
            Task { await viewModel.purchase() }
        } label: {
            Group {
                if viewModel.isPurchasing {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("購入する")
                        .font(.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: CornerRadius.button))
            .foregroundStyle(.white)
        }
        .disabled(viewModel.isPurchasing)
    }

    private var restoreButton: some View {
        Button {
            Task { await viewModel.restore() }
        } label: {
            Text("購入を復元")
                .font(.subheadline)
        }
        .disabled(viewModel.isPurchasing)
    }

    private var legalLinks: some View {
        VStack(spacing: Spacing.xs) {
            Text("購入することで、以下の規約に同意したものとみなされます。")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: Spacing.md) {
                Link("利用規約", destination: LegalLinks.termsOfService)
                Text("・").foregroundStyle(.secondary)
                Link("プライバシーポリシー", destination: LegalLinks.privacyPolicy)
            }
            .font(.caption)
        }
        .frame(maxWidth: .infinity)
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }
}

private struct BenefitRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: icon)
                .frame(width: 28)
                .foregroundStyle(.tint)
            Text(title)
                .font(.subheadline)
        }
    }
}

private struct PlanCard: View {
    let title: String
    let price: String
    let subtitle: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text(price)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
            .padding(Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.card)
                    .stroke(isSelected ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: 2)
            )
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.card)
                    .fill(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}
