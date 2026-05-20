import SwiftUI
import SwiftData
import GoogleMobileAds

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

        // AdMob SDK の初期化（広告表示の前に必須）
        // ATT の許可状態に応じて、SDK が自動でパーソナライズ広告 / 非パーソナライズ広告を切り替える
        MobileAds.shared.start(completionHandler: nil)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .appContainer(container)
        }
        .modelContainer(modelContainer)
    }
}
