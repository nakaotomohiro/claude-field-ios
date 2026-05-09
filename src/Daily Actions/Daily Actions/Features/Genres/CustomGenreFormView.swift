import SwiftUI

struct CustomGenreFormView: View {
    @Bindable var viewModel: CustomGenreFormViewModel
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let colorColumns = [GridItem(.adaptive(minimum: 44, maximum: 50), spacing: Spacing.sm)]
    private let iconColumns = [GridItem(.adaptive(minimum: 44, maximum: 50), spacing: Spacing.sm)]

    var body: some View {
        NavigationStack {
            Form {
                Section("ジャンル名") {
                    TextField("例: 投資", text: $viewModel.name)
                }

                Section {
                    LazyVGrid(columns: colorColumns, spacing: Spacing.sm) {
                        ForEach(GenreColorPalette.presets, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Circle()
                                        .stroke(viewModel.colorHex == hex ? Color.primary : Color.clear, lineWidth: 3)
                                )
                                .onTapGesture { viewModel.colorHex = hex }
                                .accessibilityLabel("カラー \(hex)")
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("カラー")
                }

                Section {
                    LazyVGrid(columns: iconColumns, spacing: Spacing.sm) {
                        ForEach(GenreColorPalette.presetIcons, id: \.self) { icon in
                            Image(systemName: icon)
                                .font(.system(size: 20))
                                .frame(width: 40, height: 40)
                                .foregroundStyle(viewModel.iconSystemName == icon ? Color(hex: viewModel.colorHex) : .secondary)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(viewModel.iconSystemName == icon ? Color(hex: viewModel.colorHex) : Color.gray.opacity(0.2), lineWidth: 2)
                                )
                                .onTapGesture { viewModel.iconSystemName = icon }
                                .accessibilityLabel(icon)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("アイコン")
                }

                Section("プレビュー") {
                    HStack(spacing: Spacing.md) {
                        Image(systemName: viewModel.iconSystemName)
                            .font(.system(size: 24))
                            .foregroundStyle(Color(hex: viewModel.colorHex))
                        Text(viewModel.name.isEmpty ? "ジャンル名" : viewModel.name)
                            .font(.body)
                            .fontWeight(.semibold)
                    }
                    .padding(.vertical, Spacing.xs)
                }
            }
            .navigationTitle(viewModel.isEditing ? "ジャンルを編集" : "ジャンルを追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        viewModel.save()
                        if viewModel.didSave {
                            onSaved()
                            dismiss()
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.dismissError() } }
        )
    }
}
