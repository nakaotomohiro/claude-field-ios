import SwiftUI

struct GenrePickerView: View {
    let genres: [HabitGenreReference]
    @Binding var selection: HabitGenreReference

    private let columns = [GridItem(.adaptive(minimum: 80, maximum: 110), spacing: Spacing.sm)]

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.sm) {
                ForEach(genres, id: \.rawIdentifier) { reference in
                    GenreCell(
                        reference: reference,
                        isSelected: reference == selection,
                        onTap: { selection = reference }
                    )
                }
            }
            .padding(.vertical, Spacing.xs)
        }
        .frame(height: 180)
    }
}

private struct GenreCell: View {
    let reference: HabitGenreReference
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: Spacing.xs) {
                Image(systemName: reference.iconSystemName)
                    .font(.system(size: 24))
                    .foregroundStyle(reference.color)
                    .frame(maxWidth: .infinity)
                Text(reference.displayName)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.primary)
            }
            .padding(.vertical, Spacing.sm)
            .padding(.horizontal, Spacing.xs)
            .frame(minWidth: 70)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.button)
                    .fill(isSelected ? reference.color.opacity(0.15) : Color.gray.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.button)
                    .stroke(isSelected ? reference.color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(reference.displayName)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
