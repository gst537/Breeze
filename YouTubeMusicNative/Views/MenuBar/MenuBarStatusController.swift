import AppKit
import SwiftUI
import Combine

public typealias CurrentTrack = TrackState

public final class MenuBarStatusController: NSObject, ObservableObject, NSPopoverDelegate {
    public static let shared = MenuBarStatusController()

    @Published public private(set) var isPopoverVisible: Bool = false
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var currentTrack: TrackState = .empty

    public private(set) var statusItem: NSStatusItem?
    public private(set) var popover: NSPopover?

    private var cancellables = Set<AnyCancellable>()
    private let appState: AppState
    private var hostingView: NSView?

    public init(appState: AppState = .shared) {
        self.appState = appState
        self.isPlaying = appState.currentTrack.isPlaying
        self.currentTrack = appState.currentTrack
        super.init()
        setupObservers()
    }

    public func setup() {
        guard statusItem == nil else { return }

        // Create NSStatusItem with variable length
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.statusItem = item

        if let button = item.button {
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])

            // Embed StatusItemView with active animated sound-wave indicator
            let statusView = StatusItemView(appState: appState)
            let host = NonHitTestingHostingView(rootView: statusView)
            host.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(host)

            NSLayoutConstraint.activate([
                host.leadingAnchor.constraint(equalTo: button.leadingAnchor),
                host.trailingAnchor.constraint(equalTo: button.trailingAnchor),
                host.topAnchor.constraint(equalTo: button.topAnchor),
                host.bottomAnchor.constraint(equalTo: button.bottomAnchor)
            ])
            self.hostingView = host
        }

        _ = ensurePopoverCreated()

        updatePlaybackState(isPlaying: appState.currentTrack.isPlaying, track: appState.currentTrack)
    }

    private func setupObservers() {
        appState.$currentTrack
            .receive(on: DispatchQueue.main)
            .sink { [weak self] track in
                self?.updatePlaybackState(isPlaying: track.isPlaying, track: track)
            }
            .store(in: &cancellables)
    }

    public func updatePlaybackState(isPlaying: Bool, track: CurrentTrack) {
        self.isPlaying = isPlaying
        self.currentTrack = track
    }

    @discardableResult
    public func ensurePopoverCreated() -> NSPopover {
        if let existing = popover {
            return existing
        }
        let p = NSPopover()
        p.contentSize = NSSize(width: 320, height: 420)
        p.behavior = .transient
        p.animates = true
        p.contentViewController = NSHostingController(rootView: MenuBarPopoverView(appState: appState))
        p.delegate = self
        self.popover = p
        return p
    }

    @objc public func handleStatusItemClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }

        if event.type == .rightMouseUp || event.type == .rightMouseDown ||
           (event.modifierFlags.contains(.control) && (event.type == .leftMouseUp || event.type == .leftMouseDown)) {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    public func togglePopover() {
        if isPopoverVisible || (popover?.isShown == true) {
            hidePopover()
        } else {
            showPopover()
        }
    }

    public func showPopover(relativeTo view: NSView? = nil) {
        let p = ensurePopoverCreated()
        if let targetView = view ?? statusItem?.button {
            p.show(relativeTo: targetView.bounds, of: targetView, preferredEdge: .minY)
        }
        isPopoverVisible = true
    }

    public func hidePopover() {
        popover?.performClose(nil)
        isPopoverVisible = false
    }

    public func showContextMenu(relativeTo view: NSView? = nil) {
        let menu = NSMenu(title: "YouTube Music Quick Menu")

        let playPauseItem = NSMenuItem(
            title: appState.currentTrack.isPlaying ? "Pause" : "Play",
            action: #selector(contextTogglePlay),
            keyEquivalent: ""
        )
        playPauseItem.target = self
        menu.addItem(playPauseItem)

        let nextItem = NSMenuItem(
            title: "Next Track",
            action: #selector(contextNext),
            keyEquivalent: ""
        )
        nextItem.target = self
        menu.addItem(nextItem)

        let prevItem = NSMenuItem(
            title: "Previous Track",
            action: #selector(contextPrevious),
            keyEquivalent: ""
        )
        prevItem.target = self
        menu.addItem(prevItem)

        menu.addItem(NSMenuItem.separator())

        let openItem = NSMenuItem(
            title: "Open YouTube Music",
            action: #selector(contextOpenApp),
            keyEquivalent: ""
        )
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Quit YouTube Music",
            action: #selector(contextQuit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        if let targetView = view ?? statusItem?.button {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: targetView.bounds.height + 4), in: targetView)
        }
    }

    @objc private func contextTogglePlay() {
        appState.togglePlay()
    }

    @objc private func contextNext() {
        appState.next()
    }

    @objc private func contextPrevious() {
        appState.previous()
    }

    @objc private func contextOpenApp() {
        appState.showPlayerWindow()
    }

    @objc private func contextQuit() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - NSPopoverDelegate

    public func popoverWillShow(_ notification: Notification) {
        isPopoverVisible = true
    }

    public func popoverDidClose(_ notification: Notification) {
        isPopoverVisible = false
    }
}

/// Hosting view that allows mouse events to pass through to the underlying NSStatusBarButton
final class NonHitTestingHostingView<Content: View>: NSHostingView<Content> {
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}
