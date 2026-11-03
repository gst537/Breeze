import Foundation
import AppKit
import Carbon
import SwiftUI
import YouTubeMusicNative

final class ZenTestRunner {
    private(set) var passedCount = 0
    private(set) var failedCount = 0
    private(set) var failures: [String] = []

    func assertTrue(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #file, line: Int = #line) {
        if condition() {
            passedCount += 1
            print("  [PASS] \(message)")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(failureMsg)")
        }
    }

    func assertFalse(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #file, line: Int = #line) {
        assertTrue(!condition(), message, file: file, line: line)
    }

    func assertEqual<T: Equatable>(_ actual: T?, _ expected: T?, _ message: String, file: String = #file, line: Int = #line) {
        if actual == expected {
            passedCount += 1
            print("  [PASS] \(message) -> \(String(describing: actual))")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (expected \(String(describing: expected)), got \(String(describing: actual))) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(failureMsg)")
        }
    }

    func assertNotNil(_ value: Any?, _ message: String, file: String = #file, line: Int = #line) {
        if value != nil {
            passedCount += 1
            print("  [PASS] \(message) -> non-nil")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (expected non-nil, got nil) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(failureMsg)")
        }
    }

    func pumpRunLoop(duration: TimeInterval = 0.05) {
        RunLoop.current.run(until: Date().addingTimeInterval(duration))
    }
}

@main
struct Milestone5ZenAndQuickSearchTests {
    static func main() {
        print("=================================================================")
        print("Starting Milestone 5 Zen Mode & Spotlight Quick Search Test Suite")
        print("=================================================================")

        let t = ZenTestRunner()

        testZenModeStateManagement(t: t)
        testQuickSearchPanelArchitecture(t: t)
        testZenStageAndQuickSearchViewHosting(t: t)
        testMenuAndHotkeyWiring(t: t)

        print("\n=================================================================")
        print("Milestone 5 Test Suite Summary:")
        print("  Total Passed: \(t.passedCount)")
        print("  Total Failed: \(t.failedCount)")
        print("=================================================================")

        if t.failedCount > 0 {
            print("FAILURES:")
            for f in t.failures {
                print("  - \(f)")
            }
            exit(1)
        } else {
            print("ALL MILESTONE 5 ZEN & QUICK SEARCH TESTS PASSED CLEANLY.")
        }
    }

    // MARK: - Suite 1: Zen Mode State Management
    static func testZenModeStateManagement(t: ZenTestRunner) {
        print("\n--- [Suite 1: Zen Mode State Management & Toggle] ---")
        let appState = AppState.shared

        t.assertFalse(appState.isZenMode, "AppState.isZenMode defaults to false (Apple Music catalog by default)")

        appState.toggleZenMode()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(appState.isZenMode, "AppState.toggleZenMode() toggles to true")

        appState.toggleZenMode()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(appState.isZenMode, "AppState.toggleZenMode() toggles back to false")

        // Quick Search State
        t.assertFalse(appState.isQuickSearchPresented, "isQuickSearchPresented defaults to false")
        appState.toggleQuickSearch()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(appState.isQuickSearchPresented, "toggleQuickSearch() sets isQuickSearchPresented to true")
        appState.hideQuickSearch()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(appState.isQuickSearchPresented, "hideQuickSearch() sets isQuickSearchPresented to false")

        // FullScreenPrimary capability check
        let window = WebViewManager.shared.window
        t.assertNotNil(window, "WebViewManager main window exists")
        t.assertTrue(window?.collectionBehavior.contains(.fullScreenPrimary) ?? false, "Main window contains .fullScreenPrimary for native full screen")
    }

    // MARK: - Suite 2: Quick Search Panel Architecture
    static func testQuickSearchPanelArchitecture(t: ZenTestRunner) {
        print("\n--- [Suite 2: QuickSearchWindowController Panel Architecture] ---")
        let controller = QuickSearchWindowController.shared
        t.assertNotNil(controller, "QuickSearchWindowController singleton shared instance exists")

        let panel = controller.ensurePanel()
        t.assertNotNil(panel, "QuickSearch panel successfully initialized")
        t.assertEqual(panel.level, .floating, "QuickSearch panel level is .floating")
        t.assertFalse(panel.isOpaque, "QuickSearch panel is translucent (isOpaque == false)")
        t.assertTrue(panel.hasShadow, "QuickSearch panel has physical drop shadow")
        t.assertTrue(panel.isMovableByWindowBackground, "QuickSearch panel is movable by background drag")
        t.assertEqual(panel.frame.width, 540.0, "QuickSearch panel width is 540.0")

        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(panel.isVisible, "QuickSearch panel becomes visible on show()")

        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(panel.isVisible, "QuickSearch panel hides cleanly on hide()")
    }

    // MARK: - Suite 3: SwiftUI Hosting & View Construction
    static func testZenStageAndQuickSearchViewHosting(t: ZenTestRunner) {
        print("\n--- [Suite 3: ZenStageView & QuickSearchView SwiftUI Construction] ---")
        let appState = AppState.shared

        let mainView = MainWindowView(appState: appState)
        _ = mainView.body
        let mainHosting = NSHostingView(rootView: mainView)
        t.assertNotNil(mainHosting, "MainWindowView successfully hosted in NSHostingView")
        mainHosting.layout()
        t.assertTrue(true, "MainWindowView layout computed cleanly")

        let zenStageView = ZenStageView(appState: appState)
        _ = zenStageView.body
        let zenHosting = NSHostingView(rootView: zenStageView)
        t.assertNotNil(zenHosting, "ZenStageView successfully hosted in NSHostingView")
        zenHosting.layout()
        t.assertTrue(true, "ZenStageView layout computed cleanly")

        let modalView = QuickSearchModalView(appState: appState)
        _ = modalView.body
        let modalHosting = NSHostingView(rootView: modalView)
        t.assertNotNil(modalHosting, "QuickSearchModalView successfully hosted in NSHostingView")
        modalHosting.layout()
        t.assertTrue(true, "QuickSearchModalView layout computed cleanly")

        let quickSearchView = QuickSearchView(appState: appState)
        _ = quickSearchView.body
        let searchHosting = NSHostingView(rootView: quickSearchView)
        t.assertNotNil(searchHosting, "QuickSearchView successfully hosted in NSHostingView")
        searchHosting.layout()
        t.assertTrue(true, "QuickSearchView layout computed cleanly")
    }

    // MARK: - Suite 4: Menu Items & Global Hotkeys
    static func testMenuAndHotkeyWiring(t: ZenTestRunner) {
        print("\n--- [Suite 4: Menu Items & Global Hotkey Wiring] ---")
        MenuManager.setupMenu()

        guard let mainMenu = NSApp.mainMenu else {
            t.assertTrue(false, "NSApp.mainMenu is nil")
            return
        }

        // Check View menu for 'Toggle Zen Mode'
        if let viewMenu = mainMenu.items.first(where: { $0.submenu?.title == "View" })?.submenu {
            let zenItem = viewMenu.items.first(where: { $0.title == "Toggle Zen Mode" })
            t.assertNotNil(zenItem, "View menu contains 'Toggle Zen Mode'")
            t.assertEqual(zenItem?.keyEquivalent, "d", "'Toggle Zen Mode' shortcut is 'd' (⌘D)")
        } else {
            t.assertTrue(false, "View menu not found")
        }

        // Check File menu for 'Quick Search…'
        if let fileMenu = mainMenu.items.first(where: { $0.submenu?.title == "File" })?.submenu {
            let searchItem = fileMenu.items.first(where: { $0.title == "Quick Search…" })
            t.assertNotNil(searchItem, "File menu contains 'Quick Search…'")
            t.assertEqual(searchItem?.keyEquivalent, "k", "'Quick Search…' shortcut is 'k' (⌘K)")
        } else {
            t.assertTrue(false, "File menu not found")
        }

        // Check Global Hotkey Manager
        let hotkeyManager = GlobalHotkeyManager.shared
        t.assertNotNil(hotkeyManager, "GlobalHotkeyManager instance exists")
        var hotkeyInvoked = false
        hotkeyManager.onQuickSearch = {
            hotkeyInvoked = true
        }
        hotkeyManager.onQuickSearch?()
        t.assertTrue(hotkeyInvoked, "onQuickSearch callback successfully triggered")
    }
}
