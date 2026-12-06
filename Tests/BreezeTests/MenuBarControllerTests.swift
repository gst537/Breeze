import AppKit
import Testing
@testable import Breeze

// MARK: - MenuBarControllerTests

@Suite("Menu bar dismiss behavior", .tags(.service))
@MainActor
struct MenuBarControllerTests {
    @Test("Clicks inside the panel or status item button do not dismiss the panel")
    func clicksInsidePanelOrStatusButtonDoNotDismiss() {
        let panelWindow = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 290, height: 235),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let statusWindow = NSWindow(
            contentRect: NSRect(x: 500, y: 900, width: 28, height: 22),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let statusFrame = NSRect(x: 500, y: 900, width: 28, height: 22)

        #expect(!MenuBarController.shouldDismissOnClick(
            eventWindow: panelWindow,
            panelWindow: panelWindow,
            statusButtonWindow: statusWindow,
            statusButtonFrame: statusFrame,
            mouseLocation: NSPoint(x: 150, y: 150)
        ))
        #expect(!MenuBarController.shouldDismissOnClick(
            eventWindow: statusWindow,
            panelWindow: panelWindow,
            statusButtonWindow: statusWindow,
            statusButtonFrame: statusFrame,
            mouseLocation: NSPoint(x: 510, y: 910)
        ))
        // Global monitors deliver nil eventWindow when another app is active; clicking the
        // menu bar icon must still fall through to togglePanel instead of closing first.
        #expect(!MenuBarController.shouldDismissOnClick(
            eventWindow: nil,
            panelWindow: panelWindow,
            statusButtonWindow: statusWindow,
            statusButtonFrame: statusFrame,
            mouseLocation: NSPoint(x: 510, y: 910)
        ))
    }

    @Test("Clicks outside both the panel and status item button dismiss the panel")
    func clicksOutsideDismiss() {
        let panelWindow = NSWindow(
            contentRect: NSRect(x: 100, y: 100, width: 290, height: 235),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let statusWindow = NSWindow(
            contentRect: NSRect(x: 500, y: 900, width: 28, height: 22),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let statusFrame = NSRect(x: 500, y: 900, width: 28, height: 22)

        #expect(MenuBarController.shouldDismissOnClick(
            eventWindow: nil,
            panelWindow: panelWindow,
            statusButtonWindow: statusWindow,
            statusButtonFrame: statusFrame,
            mouseLocation: NSPoint(x: 20, y: 20)
        ))
    }

    @Test("Status bar icon uses Draft Note template when paused and waveform when playing")
    func statusBarImageReflectsPlaybackState() {
        let pausedIcon = MenuBarController.statusBarImage(isPlaying: false)
        let playingIcon = MenuBarController.statusBarImage(isPlaying: true)

        #expect(pausedIcon != nil)
        #expect(playingIcon != nil)
        #expect(pausedIcon?.isTemplate == true)
        #expect(pausedIcon?.size == NSSize(width: 18, height: 18))
        #expect(pausedIcon?.tiffRepresentation != playingIcon?.tiffRepresentation)
    }
}
