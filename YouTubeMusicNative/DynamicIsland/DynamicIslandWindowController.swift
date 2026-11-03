import AppKit
import SwiftUI

public final class DynamicIslandWindowController: NSObject, NSWindowDelegate {
    public static let shared = DynamicIslandWindowController()

    private var panel: NSPanel?
    private var trackingArea: NSTrackingArea?
    public private(set) var isVisible: Bool = false
    public private(set) var isExpanded: Bool = false

    private let collapsedSize = NSSize(width: 190, height: 32)
    private let expandedSize = NSSize(width: 360, height: 124)

    private override init() {
        super.init()
    }

    public func show() {
        if panel == nil {
            setupPanel()
        }

        updatePosition(size: isExpanded ? expandedSize : collapsedSize, animate: false)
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
        let targetSize = expanded ? expandedSize : collapsedSize
        updatePosition(size: targetSize, animate: true)
        updateContent()
    }

    private func setupPanel() {
        let p = NSPanel(
            contentRect: NSRect(origin: .zero, size: collapsedSize),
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
        let view = DynamicIslandView(
            appState: AppState.shared,
            isExpanded: isExpanded,
            onToggleExpand: { [weak self] in
                guard let self = self else { return }
                self.setExpanded(!self.isExpanded)
            }
        )
        panel.contentView = NSHostingView(rootView: view)
    }

    private func updatePosition(size: NSSize, animate: Bool) {
        guard let screen = NSScreen.main, let panel = panel else { return }
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame

        // Center horizontally
        let x = screenFrame.midX - (size.width / 2.0)
        // Position snugly at top of screen (or just below top edge)
        let y = screenFrame.maxY - size.height - 4.0

        let newFrame = NSRect(x: x, y: y, width: size.width, height: size.height)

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

    @objc public func mouseEntered(with event: NSEvent) {
        setExpanded(true)
    }

    @objc public func mouseExited(with event: NSEvent) {
        setExpanded(false)
    }
}
