import SwiftUI
import AppKit
import Carbon

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        DispatchQueue.main.async {
            MenuManager.setupMenu()
        }
        NowPlayingManager.shared.start()

        // 1. Listen for standard activation (Spotlight, Finder, Cmd+Tab)
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.reopenWindowIfNeeded()
        }

        // 2. Intercept Dock icon clicks even when app is already active
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleReopenAppleEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kCoreEventClass),
            andEventID: AEEventID(kAEReopenApplication)
        )

        WebViewManager.shared.showPlayerWindow()
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WebViewManager.shared.showPlayerWindow()
        return true
    }

    @objc private func handleReopenAppleEvent(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        WebViewManager.shared.showPlayerWindow()
    }

    private func reopenWindowIfNeeded() {
        if let window = WebViewManager.shared.window, !window.isVisible {
            WebViewManager.shared.showPlayerWindow()
        }
    }
}

@main
struct YouTubeMusicNativeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState.shared

    init() {
        AppState.shared.start()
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
