import AppKit
import SwiftUI
import Combine

public final class DynamicIslandWindowController: NSObject, ObservableObject, NSWindowDelegate {
    public static let shared = DynamicIslandWindowController()

    // MARK: - Published State
    @Published public private(set) var isVisible: Bool = false
    @Published public private(set) var mode: IslandMode = .compact
    @Published public private(set) var isPinned: Bool = false
    @Published public private(set) var notchGeometry: NotchGeometry = NotchGeometry()

    // Backward compatibility for existing empirical tests and external callers
    public var isExpanded: Bool {
        mode == .expanded
    }

    // MARK: - Private Properties
    private var panel: NSPanel?
    private var hostingView: NSHostingView<AtollDynamicIslandView>?
    private var trackingArea: NSTrackingArea?
    private var exitGraceTimer: Timer?
    private var userDismissed: Bool = false
    private var isSuppressedByFullScreen: Bool = false
    private var cancellables = Set<AnyCancellable>()
    private var lastTrackId: String = ""

    // MARK: - Lifecycle
    private override init() {
        super.init()
        registerObservers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        exitGraceTimer?.invalidate()
    }

    // MARK: - Notification Observers
    private func registerObservers() {
        // Fullscreen space transitions
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowDidEnterFullScreen),
            name: NSWindow.willEnterFullScreenNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowDidExitFullScreen),
            name: NSWindow.didExitFullScreenNotification,
            object: nil
        )

        // Screen configuration / hotplug / resolution changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        // Fullscreen Stage presentation
        AppState.shared.$isFullscreenStagePresented
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isFullscreen in
                guard let self = self else { return }
                if isFullscreen {
                    self.panel?.orderOut(nil)
                } else if self.isVisible && !self.isSuppressedByFullScreen {
                    self.updatePosition(animate: false)
                    self.panel?.orderFront(nil)
                }
            }
            .store(in: &cancellables)

        // Extended Player Stage presentation
        AppState.shared.$isExtendedPlayerPresented
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isExtended in
                guard let self = self else { return }
                if isExtended {
                    self.panel?.orderOut(nil)
                } else if self.isVisible && !self.isSuppressedByFullScreen && !AppState.shared.isFullscreenStagePresented {
                    self.updatePosition(animate: false)
                    self.panel?.orderFront(nil)
                }
            }
            .store(in: &cancellables)

        // Auto-show Dynamic Island at hardware notch on track transition or initial play start.
        // Filters out continuous 1-second progress ticks to avoid infinite auto-show loops.
        AppState.shared.$currentTrack
            .map { (isPlaying: $0.isPlaying, title: $0.title, artist: $0.artist) }
            .removeDuplicates { (lhs: (isPlaying: Bool, title: String, artist: String), rhs: (isPlaying: Bool, title: String, artist: String)) -> Bool in
                lhs.isPlaying == rhs.isPlaying && lhs.title == rhs.title && lhs.artist == rhs.artist
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] (track: (isPlaying: Bool, title: String, artist: String)) in
                guard let self = self else { return }
                guard track.isPlaying else { return }

                let currentId = "\(track.title)-\(track.artist)"
                if !track.title.isEmpty && currentId != self.lastTrackId {
                    // Reset user dismissal flag when a new track starts playing
                    self.userDismissed = false
                    self.lastTrackId = currentId
                }

                if !self.userDismissed && !self.isVisible && !self.isSuppressedByFullScreen
                    && !AppState.shared.isFullscreenStagePresented
                    && !AppState.shared.isExtendedPlayerPresented {
                    self.show()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Multi-Monitor Screen Selection
    private var preferredNotchScreen: NSScreen? {
        NSScreen.screens.first(where: { $0.auxiliaryTopLeftArea != nil }) ?? NSScreen.main ?? NSScreen.screens.first
    }

    // MARK: - Notification Handlers
    @objc private func handleScreenParametersChanged(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            guard let screen = self.preferredNotchScreen else { return }
            self.notchGeometry = NotchGeometry(screen: screen)
            if self.isVisible {
                self.updatePosition(animate: false)
                self.panel?.invalidateShadow()
            }
        }
    }

    @objc private func handleWindowDidEnterFullScreen(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isSuppressedByFullScreen = true
            self.panel?.orderOut(nil)
        }
    }

    @objc private func handleWindowDidExitFullScreen(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isSuppressedByFullScreen = false
            if self.isVisible {
                self.updatePosition(animate: false)
                self.panel?.orderFront(nil)
            }
        }
    }

    // MARK: - Public Window Controls
    public func show() {
        userDismissed = false
        notchGeometry = NotchGeometry(screen: preferredNotchScreen)
        if panel == nil {
            setupPanel()
        }

        updatePosition(animate: false)
        panel?.orderFront(nil)
        panel?.invalidateShadow()
        isVisible = true
    }

    public func hide() {
        exitGraceTimer?.invalidate()
        exitGraceTimer = nil
        userDismissed = true
        panel?.orderOut(nil)
        isVisible = false
        mode = .compact
        isPinned = false
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    // MARK: - Mode & Expansion Controls
    public func setMode(_ newMode: IslandMode, animate: Bool = true) {
        guard mode != newMode else { return }
        mode = newMode
        updatePosition(animate: animate)
        updateHostingView()

        if animate {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in
                self?.panel?.invalidateShadow()
            }
        } else {
            panel?.invalidateShadow()
        }
    }

    public func setExpanded(_ expanded: Bool) {
        setMode(expanded ? .expanded : .compact, animate: true)
    }

    public func setExpanded(_ expanded: Bool, animate: Bool) {
        setMode(expanded ? .expanded : .compact, animate: animate)
    }

    public func toggleExpand() {
        setExpanded(!isExpanded)
    }

    public func togglePin() {
        isPinned.toggle()
        if isPinned {
            exitGraceTimer?.invalidate()
            exitGraceTimer = nil
            if mode == .compact {
                setMode(.expanded, animate: true)
            }
        }
    }

    public func setPinned(_ pinned: Bool) {
        isPinned = pinned
        if isPinned {
            exitGraceTimer?.invalidate()
            exitGraceTimer = nil
        }
    }

    // MARK: - AppKit Panel Setup
    private func setupPanel() {
        guard let screen = preferredNotchScreen else { return }
        notchGeometry = NotchGeometry(screen: screen)

        let initialFrame = targetFrame(for: mode, on: screen)

        let p = NSPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = NSWindow.Level(Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)
        p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        p.isMovableByWindowBackground = false
        p.delegate = self

        // Instantiate AtollDynamicIslandView once and maintain in persistent NSHostingView
        let rootView = AtollDynamicIslandView(
            appState: AppState.shared,
            geometry: notchGeometry,
            mode: mode,
            onToggleExpand: { [weak self] in
                self?.toggleExpandFromClick()
            }
        )
        let hosting = NSHostingView(rootView: rootView)
        hosting.frame = NSRect(origin: .zero, size: initialFrame.size)
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting

        self.panel = p
        self.hostingView = hosting

        setupTrackingArea()
    }

    private func updateHostingView() {
        guard let hosting = hostingView else { return }
        hosting.rootView = AtollDynamicIslandView(
            appState: AppState.shared,
            geometry: notchGeometry,
            mode: mode,
            onToggleExpand: { [weak self] in
                self?.toggleExpandFromClick()
            }
        )
    }

    private func toggleExpandFromClick() {
        switch mode {
        case .compact:
            setMode(.expanded, animate: true)
            isPinned = true
        case .medium:
            setMode(.expanded, animate: true)
            isPinned = true
        case .expanded:
            setMode(.compact, animate: true)
            isPinned = false
        }
    }

    // MARK: - Target Frame Calculation
    public func targetFrame(for targetMode: IslandMode, on screen: NSScreen) -> NSRect {
        let geom = (screen == preferredNotchScreen) ? notchGeometry : NotchGeometry(screen: screen)

        let targetWidth: CGFloat
        let targetHeight: CGFloat

        switch targetMode {
        case .compact:
            targetWidth = geom.effectiveCompactWidth
            targetHeight = geom.effectiveCompactHeight
        case .medium:
            targetWidth = geom.mediumWidth
            targetHeight = geom.mediumHeight
        case .expanded:
            targetWidth = geom.expandedWidth
            targetHeight = geom.expandedHeight
        }

        let targetX: CGFloat
        let targetY: CGFloat

        if targetMode == .compact {
            if geom.hasPhysicalNotch {
                // Anchored flush with top edge flanking the camera housing
                targetX = geom.notchX - ((targetWidth - geom.notchWidth) / 2.0)
                targetY = screen.frame.maxY - targetHeight
            } else {
                // Centered compact pill floating below menu bar
                targetX = screen.frame.midX - (targetWidth / 2.0)
                targetY = screen.visibleFrame.maxY - targetHeight - 4.0
            }
        } else {
            // Medium or Expanded
            if geom.hasPhysicalNotch {
                // Centered on notch, completely below physical camera bezel with strict >= 6pt safety margin
                targetX = geom.notchX + (geom.notchWidth / 2.0) - (targetWidth / 2.0)
                targetY = (screen.frame.maxY - geom.notchHeight) - targetHeight - 6.0
            } else {
                // Centered floating below menu bar with 8pt margin
                targetX = screen.frame.midX - (targetWidth / 2.0)
                targetY = screen.visibleFrame.maxY - targetHeight - 8.0
            }
        }

        return NSRect(x: targetX, y: targetY, width: targetWidth, height: targetHeight)
    }

    private func updatePosition(animate: Bool) {
        guard let screen = preferredNotchScreen, let panel = panel else { return }
        notchGeometry = NotchGeometry(screen: screen)

        let newFrame = targetFrame(for: mode, on: screen)

        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.32
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(newFrame, display: true)
            }
        } else {
            panel.setFrame(newFrame, display: true)
        }

        panel.invalidateShadow()
        setupTrackingArea()
    }

    // MARK: - Tracking Area & Hover Interaction
    private func setupTrackingArea() {
        guard let contentView = panel?.contentView else { return }
        if let existing = trackingArea {
            contentView.removeTrackingArea(existing)
        }

        let area = NSTrackingArea(
            rect: contentView.bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        contentView.addTrackingArea(area)
        self.trackingArea = area
    }

    @objc public func mouseEntered(with event: NSEvent) {
        exitGraceTimer?.invalidate()
        exitGraceTimer = nil

        guard !isPinned else { return }
        if mode == .compact {
            setMode(.medium, animate: true)
        }
    }

    @objc public func mouseExited(with event: NSEvent) {
        guard !isPinned else { return }

        exitGraceTimer?.invalidate()
        exitGraceTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self = self, !self.isPinned else { return }
            self.setMode(.compact, animate: true)
        }
    }
}
