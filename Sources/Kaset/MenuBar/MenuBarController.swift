import AppKit
import SwiftUI

// MARK: - MenuBarController

/// Manages the system menu bar companion with an active waveform sound-wave indicator
/// and a rich Obsidian Black & Crimson popover player card.
@MainActor
final class MenuBarController: NSObject {
    static let shared = MenuBarController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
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
            button.image = NSImage(
                systemSymbolName: "music.note",
                accessibilityDescription: "YT Music"
            )
            button.target = self
            button.action = #selector(self.togglePopover(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 290, height: 235)
        popover.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView(playerService: playerService)
        )
        self.popover = popover

        self.startObservation()
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = self.statusItem?.button, let popover = self.popover else { return }

        let currentEvent = NSApplication.shared.currentEvent
        if currentEvent?.type == .rightMouseUp {
            self.showContextMenu()
            return
        }

        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Open YT Music", action: #selector(self.openApp), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        let playTitle = (self.playerService?.isPlaying == true) ? "Pause" : "Play"
        menu.addItem(NSMenuItem(title: playTitle, action: #selector(self.togglePlay), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Next", action: #selector(self.nextTrack), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Previous", action: #selector(self.previousTrack), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit YT Music", action: #selector(self.quitApp), keyEquivalent: "q"))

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

    private func updateStatusIcon() {
        guard let button = self.statusItem?.button else { return }
        let isPlaying = self.playerService?.isPlaying == true
        let iconName = isPlaying ? "waveform" : "music.note"
        button.image = NSImage(
            systemSymbolName: iconName,
            accessibilityDescription: "YT Music"
        )
    }
}

