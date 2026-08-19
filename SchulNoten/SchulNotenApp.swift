import SwiftUI

@main
struct SchulNotenApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .preferredColorScheme(.dark)
                .onAppear { WidgetDataStore.update(from: appState) }
        }
    }
}
