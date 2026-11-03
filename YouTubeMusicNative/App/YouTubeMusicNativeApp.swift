import SwiftUI
import AppKit

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        MenuManager.setupMenu()
        NowPlayingManager.shared.start()
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WebViewManager.shared.showPlayerWindow()
        return true
    }
}

@main
struct YouTubeMusicNativeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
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
