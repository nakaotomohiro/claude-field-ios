import SwiftUI

struct HabitRow: View {
    let item: HabitWithTodayStatus
    let isInteractive: Bool
    let onToggle: () -> Void
    let onSkip: () -> Void
    let onUndone: () -> Void
    let onEdit: () -> Void
    let onArchive: () -> Void
    let onDelete: () -> Void

    init(
        item: HabitWithTodayStatus,
        isInteractive: Bool = true,
        onToggle: @escaping () -> Void,
        onSkip: @escaping () -> Void,
        onUndone: @escaping () -> Void,
        onEdit: @escaping () -> Void,
        onArchive: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.item = item
        self.isInteractive = isInteractive
        self.onToggle = onToggle
        self.onSkip = onSkip
        self.onUndone = onUndone
        self.onEdit = onEdit
        self.onArchive = onArchive
        self.onDelete = onDelete
    }

    var body: some View {
        HStack(spacing: Spacing.md) {
            // ジャンルアクセント: 左端に色付きストライプ
            RoundedRectangle(cornerRadius: 2)
                .fill(item.genreReference.color)
                .frame(width: 4, height: 38)

            ZStack {
                Circle()
                    .fill(item.genreReference.color.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: item.genreReference.iconSystemName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(item.genreReference.color)
            }

            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(item.habit.name)
                    .font(.body)
                    .fontWeight(.semibold)
                HStack(spacing: Spacing.xs) {
                    Text("週\(item.habit.weeklyTargetCount)回")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if item.currentStreak > 0 {
                        StreakBadge(count: item.currentStreak)
                    }
                    if let minutes = item.habit.estimatedMinutes {
                        Text("約\(minutes)分")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if isInteractive {
                StatusToggleButton(
                    status: item.todayStatus,
                    tintColor: item.genreReference.color,
                    onTap: onToggle
                )
            } else {
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, Spacing.xs)
        .contextMenu {
            if isInteractive {
                if item.todayStatus != .skip {
                    Button {
                        onSkip()
                    } label: {
                        Label("今日はスキップ", systemImage: "minus.circle")
                    }
                }
                if item.todayStatus != .undone {
                    Button {
                        onUndone()
                    } label: {
                        Label("未達成に戻す", systemImage: "arrow.uturn.backward")
                    }
                }
                Divider()
            }
            Button {
                onEdit()
            } label: {
                Label("編集", systemImage: "pencil")
            }
            Button {
                onArchive()
            } label: {
                Label("アーカイブ", systemImage: "archivebox")
            }
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("削除", systemImage: "trash")
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct StreakBadge: View {
    let count: Int

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "flame.fill")
                .font(.caption2)
                .foregroundStyle(.orange)
            Text("\(count)日")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.orange)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color.orange.opacity(0.12), in: Capsule())
    }
}
