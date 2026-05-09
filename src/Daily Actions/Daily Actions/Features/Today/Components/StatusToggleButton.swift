import SwiftUI

struct StatusToggleButton: View {
    let status: RecordStatus
    let tintColor: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .stroke(tintColor.opacity(0.4), lineWidth: 2)
                    .frame(width: 36, height: 36)
                Circle()
                    .fill(fillColor)
                    .frame(width: 32, height: 32)
                Image(systemName: iconName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .opacity(iconOpacity)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
    }

    private var fillColor: Color {
        switch status {
        case .done: tintColor
        case .skip: Color.gray.opacity(0.5)
        case .undone: Color.clear
        }
    }

    private var iconName: String {
        switch status {
        case .done: "checkmark"
        case .skip: "minus"
        case .undone: "circle"
        }
    }

    private var iconOpacity: Double {
        status == .undone ? 0 : 1
    }

    private var accessibilityLabel: String { "達成ステータス切替" }

    private var accessibilityValue: String {
        switch status {
        case .done: "達成済み"
        case .skip: "スキップ"
        case .undone: "未達成"
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        StatusToggleButton(status: .undone, tintColor: .blue, onTap: {})
        StatusToggleButton(status: .done, tintColor: .blue, onTap: {})
        StatusToggleButton(status: .skip, tintColor: .blue, onTap: {})
    }
    .padding()
}
