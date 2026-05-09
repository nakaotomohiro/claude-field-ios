import SwiftUI

private struct AppContainerKey: EnvironmentKey {
    @MainActor static var defaultValue: AppContainer? { nil }
}

extension EnvironmentValues {
    var container: AppContainer? {
        get { self[AppContainerKey.self] }
        set { self[AppContainerKey.self] = newValue }
    }
}

extension View {
    func appContainer(_ container: AppContainer) -> some View {
        environment(\.container, container)
    }
}
