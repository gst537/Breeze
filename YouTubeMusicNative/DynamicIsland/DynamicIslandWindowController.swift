import AppKit
import SwiftUI

public final class DynamicIslandWindowController: NSObject, NSWindowDelegate {
    public static let shared = DynamicIslandWindowController()

    private var panel: NSPanel?
    private var trackingArea: NSTrackingArea?
    public private(set) var isVisible: Bool = false
    public private(set) var isExpanded: Bool = false
    public private(set) var notchGeometry: NotchGeometry = NotchGeometry()

    private override init() {
        super.init()
    }

    public func show() {
        notchGeometry = NotchGeometry(screen: NSScreen.main)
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
        p.hasShadow = true
        p.level = .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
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
        guard let screen = NSScreen.main, let panel = panel else { return }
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
            // Anchor wings directly flanking the physical camera notch
            targetX = notchGeometry.notchX - ((targetWidth - notchGeometry.notchWidth) / 2.0)
            targetY = notchGeometry.notchY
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
