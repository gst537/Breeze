import AppKit
import SwiftUI

// MARK: - MenuBarPanel

/// Floating non-activating panel used by the menu bar companion so it appears reliably
/// over full-screen apps and across all Spaces without stealing focus.
private final class MenuBarPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - MenuBarController

/// Manages the system menu bar companion with an active waveform sound-wave indicator
/// and a floating Obsidian Black & Crimson player card that works over full-screen apps.
@MainActor
final class MenuBarController: NSObject {
    static let shared = MenuBarController()

    private static let panelSize = NSSize(width: 290, height: 235)

    private var statusItem: NSStatusItem?
    private var panel: MenuBarPanel?
    private var globalMouseMonitor: Any?
    private var localKeyMonitor: Any?
    private var spaceObserver: NSObjectProtocol?
    private weak var playerService: PlayerService?
    private var observationTask: Task<Void, Never>?

    private override init() {
        super.init()
    }

    /// Sets up the status item and wires it to the shared PlayerService.
    func setup(playerService: PlayerService) {
        self.playerService = playerService

        guard self.statusItem == nil else { return }

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem = item

        if let button = item.button {
            button.image = Self.statusBarImage(isPlaying: false)
            button.target = self
            button.action = #selector(self.togglePanel(_:))
            button.sendAction(on: [.leftMouseDown, .rightMouseUp])
        }

        let panel = MenuBarPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovable = false
        panel.hidesOnDeactivate = false

        let hostingView = NSHostingView(
            rootView: MenuBarPopoverView(playerService: playerService)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 0.5)
                )
        )
        hostingView.frame = NSRect(origin: .zero, size: Self.panelSize)
        panel.contentView = hostingView
        self.panel = panel

        self.startObservation()
    }

    @objc private func togglePanel(_ sender: AnyObject?) {
        let currentEvent = NSApplication.shared.currentEvent
        if currentEvent?.type == .rightMouseUp {
            self.closePanel()
            self.showContextMenu()
            return
        }

        guard let panel = self.panel else { return }
        if panel.isVisible {
            self.closePanel()
        } else {
            self.showPanel()
        }
    }

    private var statusButtonScreenRect: NSRect? {
        guard let button = self.statusItem?.button,
              let buttonWindow = button.window
        else { return nil }
        return buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
    }

    static func shouldDismissOnClick(
        eventWindow: NSWindow?,
        panelWindow: NSWindow?,
        statusButtonWindow: NSWindow?,
        statusButtonFrame: NSRect?,
        mouseLocation: NSPoint
    ) -> Bool {
        if let panelWindow, eventWindow === panelWindow {
            return false
        }
        if let statusButtonWindow, eventWindow === statusButtonWindow {
            return false
        }
        if let statusButtonFrame, statusButtonFrame.contains(mouseLocation) {
            return false
        }
        return true
    }

    private func shouldDismissForMouseEvent(_ eventWindow: NSWindow?, mouseLocation: NSPoint) -> Bool {
        let statusButtonWindow = self.statusItem?.button?.window
        return Self.shouldDismissOnClick(
            eventWindow: eventWindow,
            panelWindow: self.panel,
            statusButtonWindow: statusButtonWindow,
            statusButtonFrame: statusButtonWindow?.frame ?? self.statusButtonScreenRect,
            mouseLocation: mouseLocation
        )
    }

    private func showPanel() {
        guard let buttonWindow = self.statusItem?.button?.window,
              let buttonScreenRect = self.statusButtonScreenRect,
              let panel = self.panel
        else { return }
        let screenFrame = buttonWindow.screen?.frame ?? NSScreen.main?.frame ?? .zero

        var originX = buttonScreenRect.midX - (Self.panelSize.width / 2)
        let maxX = screenFrame.maxX - Self.panelSize.width - 8
        let minX = screenFrame.minX + 8
        originX = min(max(originX, minX), maxX)

        let originY = buttonScreenRect.minY - Self.panelSize.height - 6
        panel.setFrameOrigin(NSPoint(x: originX, y: originY))

        panel.orderFrontRegardless()
        panel.makeKey()
        self.installDismissMonitors()
    }

    private func closePanel() {
        self.removeDismissMonitors()
        self.panel?.orderOut(nil)
    }

    private func installDismissMonitors() {
        self.removeDismissMonitors()

        self.globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            let mouseLocation = NSEvent.mouseLocation
            Task { @MainActor in
                guard let self else { return }
                if self.shouldDismissForMouseEvent(nil, mouseLocation: mouseLocation) {
                    self.closePanel()
                }
            }
        }

        self.localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, let panel = self.panel, panel.isVisible else { return event }
            if event.type == .keyDown, event.keyCode == 53 { // Escape
                self.closePanel()
                return nil
            }
            if (event.type == .leftMouseDown || event.type == .rightMouseDown),
               self.shouldDismissForMouseEvent(event.window, mouseLocation: NSEvent.mouseLocation)
            {
                self.closePanel()
            }
            return event
        }

        self.spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.closePanel()
            }
        }
    }

    private func removeDismissMonitors() {
        if let monitor = self.globalMouseMonitor {
            NSEvent.removeMonitor(monitor)
            self.globalMouseMonitor = nil
        }
        if let monitor = self.localKeyMonitor {
            NSEvent.removeMonitor(monitor)
            self.localKeyMonitor = nil
        }
        if let observer = self.spaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
            self.spaceObserver = nil
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open Breeze", action: #selector(self.openApp), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        let playTitle = (self.playerService?.isPlaying == true) ? "Pause" : "Play"
        menu.addItem(NSMenuItem(title: playTitle, action: #selector(self.togglePlay), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Next", action: #selector(self.nextTrack), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Previous", action: #selector(self.previousTrack), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit Breeze", action: #selector(self.quitApp), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        self.statusItem?.menu = menu
        self.statusItem?.button?.performClick(nil)
        self.statusItem?.menu = nil
    }

    @objc private func openApp() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        for window in NSApplication.shared.windows where window.canBecomeMain {
            window.makeKeyAndOrderFront(nil)
            return
        }
    }

    @objc private func togglePlay() {
        Task { await self.playerService?.playPause() }
    }

    @objc private func nextTrack() {
        Task { await self.playerService?.next() }
    }

    @objc private func previousTrack() {
        Task { await self.playerService?.previous() }
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    private func startObservation() {
        self.observationTask?.cancel()
        self.observationTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.updateStatusIcon()
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    static func statusBarImage(isPlaying: Bool) -> NSImage? {
        if isPlaying {
            return NSImage(
                systemSymbolName: "waveform",
                accessibilityDescription: "Breeze"
            )
        }
        if let customImage = PackageResourceLookup.image(named: "MenuBarIcon") {
            customImage.isTemplate = true
            customImage.size = NSSize(width: 18, height: 18)
            customImage.accessibilityDescription = "Breeze"
            return customImage
        }
        return NSImage(
            systemSymbolName: "music.note",
            accessibilityDescription: "Breeze"
        )
    }

    private func updateStatusIcon() {
        guard let button = self.statusItem?.button else { return }
        let isPlaying = self.playerService?.isPlaying == true
        button.image = Self.statusBarImage(isPlaying: isPlaying)
    }
}
