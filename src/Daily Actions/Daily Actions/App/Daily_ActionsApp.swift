import SwiftUI
import SwiftData

@main
struct Daily_ActionsApp: App {
    private let modelContainer: ModelContainer
    @State private var container: AppContainer

    init() {
        let schema = Schema([Habit.self, DailyRecord.self, CustomGenre.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container
            _container = State(initialValue: AppContainer.makeProduction(modelContext: container.mainContext))
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .appContainer(container)
        }
        .modelContainer(modelContainer)
    }
}
