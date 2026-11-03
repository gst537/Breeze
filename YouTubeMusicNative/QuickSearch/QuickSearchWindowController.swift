import AppKit
import SwiftUI

public final class QuickSearchWindowController: NSObject, NSWindowDelegate {
    public static let shared = QuickSearchWindowController()

    public private(set) var panel: NSPanel?
    private var localKeyMonitor: Any?

    private override init() {
        super.init()
    }

    @discardableResult
    public func ensurePanel() -> NSPanel {
        if let existing = self.panel { return existing }
        let contentRect = NSRect(x: 0, y: 0, width: 540, height: 320)
        let newPanel = NSPanel(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        newPanel.level = .floating
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true
        newPanel.isMovableByWindowBackground = true
        newPanel.hidesOnDeactivate = false
        newPanel.delegate = self

        let searchView = QuickSearchView(appState: AppState.shared) { [weak self] in
            self?.hide()
        }

        newPanel.contentView = NSHostingView(rootView: searchView)
        self.panel = newPanel
        return newPanel
    }

    public func show() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let panel = self.ensurePanel()

            if let mainWin = WebViewManager.shared.window, mainWin.isVisible {
                // Position centered above the main player window
                let mainFrame = mainWin.frame
                let x = mainFrame.midX - (panel.frame.width / 2.0)
                let y = mainFrame.midY - (panel.frame.height / 2.0) + 40
                panel.setFrameOrigin(NSPoint(x: x, y: y))
            } else if let screen = NSScreen.main {
                // Center on current screen
                let screenFrame = screen.visibleFrame
                let x = screenFrame.midX - (panel.frame.width / 2.0)
                let y = screenFrame.midY - (panel.frame.height / 2.0) + 80
                panel.setFrameOrigin(NSPoint(x: x, y: y))
            }

            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
            self.installKeyMonitor()
        }
    }

    public func hide() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.panel?.orderOut(nil)
            self.removeKeyMonitor()
        }
    }

    public func toggle() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let panel = self.ensurePanel()
            if panel.isVisible {
                self.hide()
            } else {
                self.show()
            }
        }
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self, let panel = self.panel, panel.isVisible else {
                return event
            }

            // ESC key (keyCode 53)
            if event.keyCode == 53 {
                self.hide()
                return nil
            }

            return event
        }
    }

    private func removeKeyMonitor() {
        if let monitor = localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            localKeyMonitor = nil
        }
    }

    public func windowDidResignKey(_ notification: Notification) {
        // Optional auto-dismiss on clicking away
    }
}
