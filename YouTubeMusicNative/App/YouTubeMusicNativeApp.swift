import SwiftUI

@main
struct YouTubeMusicNativeApp: App {
    @StateObject private var appState = AppState.shared

    init() {
        AppState.shared.start()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            WebViewManager.shared.showPlayerWindow()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverPlayerView(appState: appState)
        } label: {
            StatusItemView(appState: appState)
        }
        .menuBarExtraStyle(.window)
    }
}
