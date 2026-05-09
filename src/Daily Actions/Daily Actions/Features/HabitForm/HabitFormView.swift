import SwiftUI

struct HabitFormView: View {
    @Bindable var viewModel: HabitFormViewModel
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isShowingDeleteConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section("習慣名") {
                    TextField("例: ランニング", text: $viewModel.name)
                        .textInputAutocapitalization(.never)
                }

                Section {
                    GenrePickerView(
                        genres: viewModel.availableGenres,
                        selection: $viewModel.genreReference
                    )
                } header: {
                    Text("ジャンル")
                } footer: {
                    Text("自分のジャンルを追加するには、設定画面の「ジャンルを管理」から登録してください")
                }

                Section("週目標回数") {
                    Picker("週何回？", selection: $viewModel.weeklyTargetCount) {
                        ForEach(1...7, id: \.self) { count in
                            Text("週\(count)回").tag(count)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section {
                    Toggle("所要時間を設定する", isOn: $viewModel.hasEstimatedMinutes)
                    if viewModel.hasEstimatedMinutes {
                        Stepper("\(viewModel.estimatedMinutes) 分", value: $viewModel.estimatedMinutes, in: 1...480, step: 5)
                    }
                } header: {
                    Text("所要時間（任意）")
                }

                if viewModel.isEditing {
                    Section {
                        Button(role: .destructive) {
                            isShowingDeleteConfirm = true
                        } label: {
                            Label("この習慣を削除", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle(viewModel.isEditing ? "習慣を編集" : "習慣を追加")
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
            .onAppear {
                viewModel.reloadAvailableGenres()
            }
            .alert("エラー", isPresented: errorBinding) {
                Button("OK") { viewModel.dismissError() }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .confirmationDialog(
                "この習慣を削除しますか？",
                isPresented: $isShowingDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("削除", role: .destructive) {
                    viewModel.deleteHabit()
                    if viewModel.didSave {
                        onSaved()
                        dismiss()
                    }
                }
                Button("キャンセル", role: .cancel) {}
            } message: {
                Text("関連する記録もすべて削除されます。")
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
