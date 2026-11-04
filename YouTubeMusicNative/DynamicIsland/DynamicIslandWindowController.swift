import AppKit
import SwiftUI
import Combine

public final class DynamicIslandWindowController: NSObject, NSWindowDelegate {
    public static let shared = DynamicIslandWindowController()

    private var panel: NSPanel?
    private var trackingArea: NSTrackingArea?
    public private(set) var isVisible: Bool = false
    public private(set) var isExpanded: Bool = false
    public private(set) var notchGeometry: NotchGeometry = NotchGeometry()
    private var isSuppressedByFullScreen: Bool = false
    private var cancellables = Set<AnyCancellable>()

    private override init() {
        super.init()
        registerFullscreenObservers()
    }

    private func registerFullscreenObservers() {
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

        // Auto-show Dynamic Island at hardware notch whenever music starts playing
        AppState.shared.$currentTrack
            .receive(on: DispatchQueue.main)
            .sink { [weak self] track in
                guard let self = self else { return }
                if track.isPlaying {
                    if !self.isVisible && !self.isSuppressedByFullScreen && !AppState.shared.isFullscreenStagePresented && !AppState.shared.isExtendedPlayerPresented {
                        self.show()
                    }
                }
            }
            .store(in: &cancellables)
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

    public func show() {
        notchGeometry = NotchGeometry(screen: NotchGeometry.notchScreen)
        if panel == nil {
            setupPanel()
        }

        updatePosition(animate: false)
        panel?.orderFront(nil)
        isVisible = true
    }

    public func hide() {
        panel?.orderOut(nil)
        isVisible = false
        isExpanded = false
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    public func setExpanded(_ expanded: Bool) {
        guard isExpanded != expanded else { return }
        isExpanded = expanded
        updatePosition(animate: true)
        updateContent()
    }

    private func setupPanel() {
        let size = isExpanded
            ? NSSize(width: notchGeometry.expandedWidth, height: notchGeometry.expandedHeight)
            : NSSize(width: notchGeometry.collapsedWidth, height: notchGeometry.collapsedHeight)

        let p = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .statusBar
        // Do NOT use fullScreenAuxiliary to avoid floating over fullscreen video spaces
        p.collectionBehavior = [.canJoinAllSpaces, .stationary]
        p.isMovableByWindowBackground = false
        p.delegate = self

        self.panel = p
        updateContent()
        setupTrackingArea()
    }

    private func updateContent() {
        guard let panel = panel else { return }
        let view = AtollDynamicIslandView(
            appState: AppState.shared,
            geometry: notchGeometry,
            isExpanded: isExpanded,
            onToggleExpand: { [weak self] in
                guard let self = self else { return }
                self.setExpanded(!self.isExpanded)
            }
        )
        panel.contentView = NSHostingView(rootView: view)
    }

    private func updatePosition(animate: Bool) {
        guard let screen = NotchGeometry.notchScreen, let panel = panel else { return }
        notchGeometry = NotchGeometry(screen: screen)

        let targetWidth = isExpanded ? notchGeometry.expandedWidth : notchGeometry.collapsedWidth
        let targetHeight = isExpanded ? notchGeometry.expandedHeight : notchGeometry.collapsedHeight

        let targetX: CGFloat
        let targetY: CGFloat

        if isExpanded {
            // Center expanded card below the notch
            targetX = notchGeometry.notchX + (notchGeometry.notchWidth / 2.0) - (targetWidth / 2.0)
            targetY = screen.frame.maxY - targetHeight - 4.0
        } else {
            // Anchor wings directly flanking the physical camera notch at the top edge of the display
            targetX = notchGeometry.notchX - ((targetWidth - notchGeometry.notchWidth) / 2.0)
            targetY = screen.frame.maxY - targetHeight
        }

        let newFrame = NSRect(x: targetX, y: targetY, width: targetWidth, height: targetHeight)

        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.28
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(newFrame, display: true)
            }
        } else {
            panel.setFrame(newFrame, display: true)
        }

        setupTrackingArea()
    }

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

    // MARK: - Mouse Hover Interaction (Atoll Expand / Retract)
    @objc public func mouseEntered(with event: NSEvent) {
        setExpanded(true)
    }

    @objc public func mouseExited(with event: NSEvent) {
        setExpanded(false)
    }
}
