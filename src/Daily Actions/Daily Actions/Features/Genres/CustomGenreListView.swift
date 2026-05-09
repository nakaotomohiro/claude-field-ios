import SwiftUI

struct CustomGenreListView: View {
    @Bindable var viewModel: CustomGenreListViewModel
    @Environment(\.container) private var container

    var body: some View {
        List {
            Section {
                ForEach(HabitGenre.allCases) { genre in
                    HStack {
                        Image(systemName: genre.iconSystemName)
                            .foregroundStyle(genre.color)
                            .frame(width: 28)
                        Text(genre.displayName)
                        Spacer()
                        Text("組み込み")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("組み込みジャンル")
            } footer: {
                Text("組み込みジャンルは削除できません")
            }

            Section("自分のジャンル") {
                if viewModel.genres.isEmpty {
                    Text("まだ追加されていません。右上の「+」から追加できます")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.genres) { genre in
                        Button {
                            viewModel.requestEdit(id: genre.id)
                        } label: {
                            HStack {
                                Image(systemName: genre.iconSystemName)
                                    .foregroundStyle(Color(hex: genre.colorHex))
                                    .frame(width: 28)
                                Text(genre.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                viewModel.delete(id: genre.id)
                            } label: {
                                Label("削除", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("ジャンルを管理")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    viewModel.requestNew()
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("ジャンルを追加")
            }
        }
        .onAppear { viewModel.load() }
        .alert("エラー", isPresented: errorBinding) {
            Button("OK") { viewModel.dismissError() }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $viewModel.isShowingForm) {
            if let container {
                CustomGenreFormView(
                    viewModel: CustomGenreFormViewModel(
                        customGenreService: container.customGenreService,
                        editingGenreId: viewModel.editingGenreId
                    ),
                    onSaved: { viewModel.load() }
                )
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
