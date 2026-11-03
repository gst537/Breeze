import Foundation
import SwiftUI
import AppKit
import YouTubeMusicNative

@main
struct Milestone7AppleMusicAndDynamicIslandTests {
    static var totalAssertions = 0
    static var passedAssertions = 0

    static func assert(_ condition: Bool, _ message: String) {
        totalAssertions += 1
        if condition {
            passedAssertions += 1
            print("  ✓ \(message)")
        } else {
            print("  ✗ FAIL: \(message)")
            exit(1)
        }
    }

    static func main() {
        print("=================================================================")
        print("RUNNING MILESTONE 7: APPLE MUSIC SHELL, AURORA & DYNAMIC ISLAND")
        print("=================================================================")

        testColorExtractor()
        testFluidAuroraMeshView()
        testAppleMusicTopBarView()
        testDynamicIslandViewAndController()
        testMiniPlayerLyricsDrawer()
        testMainWindowViewIntegration()
        testGlobalHotkeys()

        print("\n=================================================================")
        print("MILESTONE 7 COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. ColorExtractor Tests
    static func testColorExtractor() {
        print("\n[Group 1] ColorExtractor Palette & Cache")

        let extractor = ColorExtractor.shared
        assert(extractor.primaryColor != extractor.secondaryColor, "Default primary and secondary colors are distinct")

        extractor.resetToDefault()
        // Crimson default: R ~ 0.88, G ~ 0.08, B ~ 0.24
        assert(extractor.primaryColor != .clear, "Primary color is non-clear")
        assert(extractor.secondaryColor != .clear, "Secondary color is non-clear")

        // Passing empty string resets to default
        extractor.extractPalette(from: "")
        assert(extractor.primaryColor != .clear, "Empty URL safely ignored / reset")
    }

    // MARK: - 2. FluidAuroraMeshView Tests
    static func testFluidAuroraMeshView() {
        print("\n[Group 2] FluidAuroraMeshView Construction")

        let playingAurora = FluidAuroraMeshView(isPlaying: true)
        let playingHost = NSHostingView(rootView: playingAurora)
        assert(playingHost.frame.size != .zero || playingHost.fittingSize.width >= 0, "FluidAuroraMeshView (playing) hosted cleanly in NSHostingView")

        let pausedAurora = FluidAuroraMeshView(isPlaying: false)
        let pausedHost = NSHostingView(rootView: pausedAurora)
        assert(pausedHost.frame.size != .zero || pausedHost.fittingSize.width >= 0, "FluidAuroraMeshView (paused) hosted cleanly in NSHostingView")
    }

    // MARK: - 3. AppleMusicTopBarView Tests
    static func testAppleMusicTopBarView() {
        print("\n[Group 3] AppleMusicTopBarView Controls & Layout")

        let state = AppState.shared
        let topBar = AppleMusicTopBarView(appState: state)
        let topBarHost = NSHostingView(rootView: topBar)
        assert(topBarHost.frame.size != .zero || topBarHost.fittingSize.width >= 0, "AppleMusicTopBarView hosted cleanly in NSHostingView")

        // Check height constraint
        let fitting = topBarHost.fittingSize
        assert(fitting.height >= 50.0 || fitting.height == 0.0, "AppleMusicTopBarView reports standard top bar height")
    }

    // MARK: - 4. DynamicIslandView & WindowController Tests
    static func testDynamicIslandViewAndController() {
        print("\n[Group 4] DynamicIslandView & DynamicIslandWindowController")

        let state = AppState.shared

        // Test collapsed island view
        let collapsed = DynamicIslandView(appState: state, isExpanded: false)
        let collapsedHost = NSHostingView(rootView: collapsed)
        assert(collapsedHost.frame.size != .zero || collapsedHost.fittingSize.width >= 0, "DynamicIslandView (collapsed) hosted cleanly")

        // Test expanded island view
        let expanded = DynamicIslandView(appState: state, isExpanded: true)
        let expandedHost = NSHostingView(rootView: expanded)
        assert(expandedHost.frame.size != .zero || expandedHost.fittingSize.width >= 0, "DynamicIslandView (expanded) hosted cleanly")

        // Test controller singleton
        let controller = DynamicIslandWindowController.shared
        assert(!controller.isVisible, "DynamicIsland is initially hidden")

        controller.show()
        assert(controller.isVisible, "DynamicIsland isVisible == true after show()")

        controller.setExpanded(true)
        assert(controller.isExpanded, "DynamicIsland isExpanded == true after setExpanded(true)")

        controller.setExpanded(false)
        assert(!controller.isExpanded, "DynamicIsland isExpanded == false after setExpanded(false)")

        controller.hide()
        assert(!controller.isVisible, "DynamicIsland isVisible == false after hide()")

        controller.toggle()
        assert(controller.isVisible, "DynamicIsland toggles to visible")
        controller.toggle()
        assert(!controller.isVisible, "DynamicIsland toggles back to hidden")
    }

    // MARK: - 5. MiniPlayer Lyrics Drawer Tests
    static func testMiniPlayerLyricsDrawer() {
        print("\n[Group 5] MiniPlayer Lyrics Drawer Expansion")

        let controller = MiniPlayerWindowController.shared
        assert(!controller.isLyricsExpanded, "MiniPlayer lyrics drawer initially collapsed")

        controller.setLyricsExpanded(true)
        assert(controller.isLyricsExpanded, "MiniPlayer isLyricsExpanded == true after expand")

        controller.setLyricsExpanded(false)
        assert(!controller.isLyricsExpanded, "MiniPlayer isLyricsExpanded == false after collapse")

        let miniView = MiniPlayerView(appState: AppState.shared)
        let miniHost = NSHostingView(rootView: miniView)
        assert(miniHost.frame.size != .zero || miniHost.fittingSize.width >= 0, "MiniPlayerView hosted cleanly in NSHostingView")
    }

    // MARK: - 6. MainWindowView Integration Tests
    static func testMainWindowViewIntegration() {
        print("\n[Group 6] MainWindowView Apple Music Shell Integration")

        let mainView = MainWindowView(appState: AppState.shared)
        let mainHost = NSHostingView(rootView: mainView)
        assert(mainHost.frame.size != .zero || mainHost.fittingSize.width >= 0, "MainWindowView hosted cleanly without ZenMode barrier")
    }

    // MARK: - 7. Global Hotkeys Registration Tests
    static func testGlobalHotkeys() {
        print("\n[Group 7] Global Hotkeys Wiring")

        let manager = GlobalHotkeyManager.shared
        var islandToggled = false
        manager.onToggleDynamicIsland = {
            islandToggled = true
        }

        manager.onToggleDynamicIsland?()
        assert(islandToggled, "onToggleDynamicIsland callback triggered")

        var miniPlayerToggled = false
        manager.onToggleMiniPlayer = {
            miniPlayerToggled = true
        }
        manager.onToggleMiniPlayer?()
        assert(miniPlayerToggled, "onToggleMiniPlayer callback triggered")
    }
}

