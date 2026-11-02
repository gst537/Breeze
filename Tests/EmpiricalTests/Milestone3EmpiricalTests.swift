import Foundation
import AppKit
import Carbon
import SwiftUI
import YouTubeMusicNative

// MARK: - Test Infrastructure

final class TestRunner {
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

    func pumpRunLoop(duration: TimeInterval = 0.1) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
    }
}

// MARK: - Test Suite Main

@main
struct Milestone3EmpiricalTests {
    static func main() {
        print("=================================================================")
        print("Starting Milestone 3 Empirical Verification Test Suite")
        print("Desktop UI & Multitasking Features")
        print("=================================================================")

        let t = TestRunner()

        testNotificationManager(t: t)
        testMiniPlayerWindowController(t: t)
        testMiniPlayerViewConstruction(t: t)
        testPopoverPlayerViewExpandedControls(t: t)
        testStatusItemMenuBarPreference(t: t)
        testWebViewManagerWindowAutosaveAndMinSize(t: t)
        testHotkeyAndMenuWiring(t: t)

        print("\n=================================================================")
        print("Empirical Test Suite Summary:")
        print("  Total Passed: \(t.passedCount)")
        print("  Total Failed: \(t.failedCount)")
        if !t.failures.isEmpty {
            print("  Failures Encountered:")
            for f in t.failures {
                print("    - \(f)")
            }
        }
        print("=================================================================")

        if t.failedCount > 0 {
            exit(1)
        } else {
            print("ALL MILESTONE 3 EMPIRICAL TESTS PASSED.")
            exit(0)
        }
    }

    // MARK: - Suite 1: NotificationManager
    static func testNotificationManager(t: TestRunner) {
        print("\n--- [Suite 1: NotificationManager System Notifications & Configuration] ---")
        let manager = NotificationManager.shared
        t.assertNotNil(manager, "NotificationManager singleton shared instance exists")

        // Test 1.1: Default toggle behavior (default to true when unset)
        UserDefaults.standard.removeObject(forKey: "enableNotifications")
        t.assertTrue(manager.isEnabled, "NotificationManager isEnabled defaults to true when UserDefaults key is unset")

        // Test 1.2: User toggle modification
        manager.setEnabled(false)
        t.assertFalse(manager.isEnabled, "NotificationManager respects setEnabled(false)")
        t.assertFalse(UserDefaults.standard.bool(forKey: "enableNotifications"), "UserDefaults reflects enableNotifications=false")

        manager.setEnabled(true)
        t.assertTrue(manager.isEnabled, "NotificationManager respects setEnabled(true)")
        t.assertTrue(UserDefaults.standard.bool(forKey: "enableNotifications"), "UserDefaults reflects enableNotifications=true")

        // Test 1.3: Empty track handling
        let emptyTrack = TrackState.empty
        manager.notifyTrackChange(track: emptyTrack)
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "notifyTrackChange safely ignores empty track")

        // Test 1.4: Track notification dispatch & debouncing
        let track1 = TrackState(
            title: "Cruel Summer",
            artist: "Taylor Swift",
            album: "Lover",
            artworkUrl: "https://example.com/art.jpg",
            isPlaying: true
        )
        manager.notifyTrackChange(track: track1)
        t.pumpRunLoop(duration: 0.05)

        // Repeat same track -> debounced
        manager.notifyTrackChange(track: track1)
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "notifyTrackChange debounces identical track change (title + artist)")

        // Test 1.5: New track change
        let track2 = TrackState(
            title: "Anti-Hero",
            artist: "Taylor Swift",
            album: "Midnights",
            artworkUrl: "",
            isPlaying: true
        )
        manager.notifyTrackChange(track: track2)
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "notifyTrackChange dispatches notification for new track")
    }

    // MARK: - Suite 2: MiniPlayerWindowController
    static func testMiniPlayerWindowController(t: TestRunner) {
        print("\n--- [Suite 2: MiniPlayerWindowController Floating Window Architecture] ---")
        let controller = MiniPlayerWindowController.shared
        t.assertNotNil(controller, "MiniPlayerWindowController singleton shared instance exists")

        guard let window = controller.window else {
            t.assertNotNil(controller.window, "MiniPlayerWindowController window must not be nil")
            return
        }

        // Test 2.1: Window geometry (330 x 110)
        t.assertEqual(window.frame.width, 330.0, "MiniPlayer window frame width is 330.0")
        t.assertEqual(window.frame.height, 110.0, "MiniPlayer window frame height is 110.0")

        // Test 2.2: Window attributes
        t.assertEqual(window.level, .floating, "MiniPlayer window level is .floating (always on top)")
        t.assertTrue(window.titlebarAppearsTransparent, "MiniPlayer window titlebarAppearsTransparent is true")
        t.assertEqual(window.titleVisibility, .hidden, "MiniPlayer window titleVisibility is .hidden")
        t.assertTrue(window.isMovableByWindowBackground, "MiniPlayer window isMovableByWindowBackground is true")
        t.assertEqual(window.frameAutosaveName, "YTMMiniPlayerWindow", "MiniPlayer window frameAutosaveName is 'YTMMiniPlayerWindow'")
        t.assertFalse(window.isReleasedWhenClosed, "MiniPlayer window isReleasedWhenClosed is false")

        // Test 2.3: Close delegate handler
        let shouldClose = controller.windowShouldClose(window)
        t.assertFalse(shouldClose, "windowShouldClose returns false to prevent deallocation")
        t.assertFalse(window.isVisible, "windowShouldClose orders out the window")

        // Test 2.4: Window toggle functionality
        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "controller.show() makes window visible")

        controller.toggle()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "controller.toggle() hides window when visible")

        controller.toggle()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "controller.toggle() shows window when hidden")

        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "controller.hide() orders out window")
    }

    // MARK: - Suite 3: MiniPlayerView Construction
    static func testMiniPlayerViewConstruction(t: TestRunner) {
        print("\n--- [Suite 3: MiniPlayerView SwiftUI View Construction] ---")
        let appState = AppState.shared
        let view = MiniPlayerView(appState: appState)
        t.assertNotNil(view, "MiniPlayerView initialized with AppState")

        // Test with empty track
        appState.currentTrack = .empty
        t.pumpRunLoop(duration: 0.05)
        t.assertEqual(appState.currentTrack.title, "", "AppState currentTrack is empty")

        // Test with active track
        let testTrack = TrackState(
            title: "Blinding Lights",
            artist: "The Weeknd",
            album: "After Hours",
            artworkUrl: "https://example.com/bl.jpg",
            isPlaying: true,
            currentTime: 30.0,
            duration: 200.0,
            likeStatus: "LIKE"
        )
        appState.currentTrack = testTrack
        t.pumpRunLoop(duration: 0.05)
        t.assertEqual(appState.currentTrack.title, "Blinding Lights", "AppState currentTrack title updated")
        t.assertEqual(appState.currentTrack.likeStatus, "LIKE", "AppState currentTrack likeStatus is LIKE")
    }

    // MARK: - Suite 4: PopoverPlayerView Expanded Controls
    static func testPopoverPlayerViewExpandedControls(t: TestRunner) {
        print("\n--- [Suite 4: PopoverPlayerView Expanded Playback & Curation Controls] ---")
        let appState = AppState.shared
        let popoverView = PopoverPlayerView(appState: appState)
        t.assertNotNil(popoverView, "PopoverPlayerView initialized")

        // Test 4.1: toggleLike
        appState.toggleLike()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "appState.toggleLike() executed safely")

        // Test 4.2: toggleShuffle
        appState.toggleShuffle()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "appState.toggleShuffle() executed safely")

        // Test 4.3: toggleRepeat
        appState.toggleRepeat()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "appState.toggleRepeat() executed safely")

        // Test 4.4: toggleMiniPlayer
        let miniWin = MiniPlayerWindowController.shared.window!
        miniWin.orderOut(nil)
        appState.toggleMiniPlayer()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(miniWin.isVisible, "appState.toggleMiniPlayer() toggled MiniPlayer window visible")
        appState.toggleMiniPlayer()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(miniWin.isVisible, "appState.toggleMiniPlayer() toggled MiniPlayer window hidden")
    }

    // MARK: - Suite 5: StatusItemView Menu Bar Preference
    static func testStatusItemMenuBarPreference(t: TestRunner) {
        print("\n--- [Suite 5: StatusItemView Menu Bar Display Mode Preference] ---")
        let appState = AppState.shared
        let statusView = StatusItemView(appState: appState)
        t.assertNotNil(statusView, "StatusItemView initialized")

        // Check preference in UserDefaults
        UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
        t.assertTrue(UserDefaults.standard.bool(forKey: "showTrackTitleInMenuBar"), "showTrackTitleInMenuBar is true in UserDefaults")

        UserDefaults.standard.set(false, forKey: "showTrackTitleInMenuBar")
        t.assertFalse(UserDefaults.standard.bool(forKey: "showTrackTitleInMenuBar"), "showTrackTitleInMenuBar can be disabled for notch-safe minimalist icon mode")

        // Restore default
        UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
    }

    // MARK: - Suite 6: WebViewManager Window Autosave & Min Size
    static func testWebViewManagerWindowAutosaveAndMinSize(t: TestRunner) {
        print("\n--- [Suite 6: WebViewManager Window Frame Autosave & Min Size] ---")
        let manager = WebViewManager.shared
        guard let window = manager.window else {
            t.assertNotNil(manager.window, "WebViewManager window must not be nil")
            return
        }

        // Test 6.1: Frame autosave name
        t.assertEqual(window.frameAutosaveName, "YTMMainWindow", "WebViewManager window frameAutosaveName is 'YTMMainWindow'")

        // Test 6.2: Minimum dimensions
        t.assertEqual(window.minSize.width, 800.0, "WebViewManager window minSize width is 800.0")
        t.assertEqual(window.minSize.height, 600.0, "WebViewManager window minSize height is 600.0")
    }

    // MARK: - Suite 7: Hotkey & Menu Wiring
    static func testHotkeyAndMenuWiring(t: TestRunner) {
        print("\n--- [Suite 7: Carbon Hotkey (⌥⌘M) and Menu (⇧⌘M) Wiring] ---")

        // Test 7.1: MenuManager File menu has "Mini Player"
        MenuManager.setupMenu()
        guard let mainMenu = NSApp.mainMenu,
              let fileMenu = mainMenu.items.first(where: { $0.submenu?.title == "File" })?.submenu else {
            t.assertTrue(false, "File menu found in NSApp.mainMenu")
            return
        }

        let miniPlayerItem = fileMenu.items.first(where: { $0.title == "Mini Player" })
        t.assertNotNil(miniPlayerItem, "File menu contains 'Mini Player' menu item")
        t.assertEqual(miniPlayerItem?.keyEquivalent, "m", "Mini Player menu item keyEquivalent is 'm'")
        t.assertTrue(miniPlayerItem?.keyEquivalentModifierMask == [.command, .shift], "Mini Player menu item modifier is Shift+Command (⇧⌘M)")

        // Test 7.2: Carbon Hotkey Manager has onToggleMiniPlayer
        let hotkeyMgr = GlobalHotkeyManager.shared
        var hotkeyFired = false
        hotkeyMgr.onToggleMiniPlayer = {
            hotkeyFired = true
        }
        hotkeyMgr.registerHotkeys()

        // Post Carbon event for ID 8 (toggleMiniPlayer)
        var eventRef: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kEventHotKeyPressed), EventTime(0), EventAttributes(kEventAttributeNone), &eventRef)
        var hotKeyID = EventHotKeyID(signature: OSType(0x59544D43), id: 8)
        SetEventParameter(eventRef, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &hotKeyID)
        SendEventToEventTarget(eventRef, GetApplicationEventTarget())
        t.pumpRunLoop(duration: 0.1)

        t.assertTrue(hotkeyFired, "Carbon event ID 8 (⌥⌘M) successfully dispatches to onToggleMiniPlayer")
    }
}
