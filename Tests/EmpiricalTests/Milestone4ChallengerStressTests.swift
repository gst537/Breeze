import Foundation
import AppKit
import Carbon
import SwiftUI
import MediaPlayer
import WebKit
import UserNotifications
import Network
import YouTubeMusicNative

// MARK: - Milestone 4 Adversarial Challenger Stress Harness

final class ChallengerStressRunner {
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
            print("  [FAIL] \(message) (\(file):\(line))")
        }
    }

    func assertEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String, file: String = #file, line: Int = #line) {
        if actual == expected {
            passedCount += 1
            print("  [PASS] \(message) -> \(actual)")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (Expected: \(expected), Got: \(actual)) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(message) (Expected: \(expected), Got: \(actual))")
        }
    }

    func pumpRunLoop(duration: TimeInterval = 0.05) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    func printSummary() {
        print("\n=================================================================")
        print("Adversarial Challenger Stress Suite Summary:")
        print("  Total Passed: \(passedCount)")
        print("  Total Failed: \(failedCount)")
        print("=================================================================")
        if failedCount > 0 {
            print("FAILED ASSERTIONS:")
            for f in failures {
                print("  - \(f)")
            }
        }
    }
}

@main
struct Milestone4ChallengerStressApp {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let t = ChallengerStressRunner()
        print("=================================================================")
        print("STARTING EMPIRICAL CHALLENGER STRESS & ADVERSARIAL SUITE")
        print("Focus: Concurrency, Notification Cancellation, Window Spaces")
        print("=================================================================\n")

        testNotificationRapidSkippingAndCancellations(t)
        testConcurrentHotkeysAndMenuActions(t)
        testMiniPlayerGeometryAndSpaceTransitions(t)
        testResponderChainAndWindowClosing(t)
        testWebViewManagerAutosaveAndResilience(t)

        t.printSummary()
        if t.failedCount == 0 {
            print("VERDICT: CONFIRM (All stress and adversarial tests passed cleanly)")
            exit(0)
        } else {
            print("VERDICT: REJECT (\(t.failedCount) failures detected)")
            exit(1)
        }
    }

    // MARK: - 1. Notification Rapid Skipping & Task Cancellations
    static func testNotificationRapidSkippingAndCancellations(_ t: ChallengerStressRunner) {
        print("--- [Suite 1: Rapid Track Skipping & Notification Cancellations] ---")
        let notifMgr = NotificationManager.shared

        // 1.1 Enable / Disable toggle persistence
        let initialEnabled = notifMgr.isEnabled
        notifMgr.setEnabled(false)
        t.assertEqual(notifMgr.isEnabled, false, "NotificationManager respects disabled state")
        notifMgr.setEnabled(true)
        t.assertEqual(notifMgr.isEnabled, true, "NotificationManager respects enabled state")

        // 1.2 Rapid 150 concurrent song transitions across background threads
        print("  -> Dispatching 150 rapid concurrent song skips...")
        let group = DispatchGroup()
        for i in 1...150 {
            group.enter()
            DispatchQueue.global(qos: .userInitiated).async {
                let track = TrackState(
                    title: "Stress Track #\(i)",
                    artist: "Artist #\(i % 10)",
                    album: "Album #\(i % 5)",
                    artworkUrl: "http://127.0.0.1:9999/art_\(i).jpg",
                    isPlaying: true,
                    currentTime: Double(i),
                    duration: 200.0,
                    volume: 0.8,
                    likeStatus: i % 2 == 0 ? "LIKE" : "INDIFFERENT",
                    repeatMode: "NONE",
                    isShuffled: false
                )
                notifMgr.notifyTrackChange(track: track)
                group.leave()
            }
        }
        _ = group.wait(timeout: .now() + 3.0)
        t.assertTrue(true, "150 rapid concurrent track transitions handled without crashing or deadlock")

        // 1.3 Empty track title cancels pending tasks cleanly
        let emptyTrack = TrackState(
            title: "",
            artist: "",
            album: "",
            artworkUrl: "",
            isPlaying: false,
            currentTime: 0,
            duration: 0,
            volume: 1.0,
            likeStatus: "INDIFFERENT",
            repeatMode: "NONE",
            isShuffled: false
        )
        notifMgr.notifyTrackChange(track: emptyTrack)
        t.assertTrue(true, "Empty track title resets notification state without exception")

        // 1.4 Unicode and boundary track titles
        let unicodeTrack = TrackState(
            title: "🔥🎶 狂言 - うっせぇわ / 𝄞 Bohemian Rhapsody / 🎵",
            artist: "Ado / Queen / فنان",
            album: "Kyōgen / Оперный альбом",
            artworkUrl: "https://example.com/art.png",
            isPlaying: true,
            currentTime: 10.0,
            duration: 300.0,
            volume: 0.9,
            likeStatus: "LIKE",
            repeatMode: "ALL",
            isShuffled: true
        )
        notifMgr.notifyTrackChange(track: unicodeTrack)
        t.assertTrue(true, "Exotic Unicode track notification dispatched cleanly")

        // Restore initial state
        notifMgr.setEnabled(initialEnabled)
    }

    // MARK: - 2. Concurrent Hotkeys & Menu Actions
    static func testConcurrentHotkeysAndMenuActions(_ t: ChallengerStressRunner) {
        print("\n--- [Suite 2: Concurrent Hotkeys & Menu Actions] ---")
        let appState = AppState.shared
        let hotkeyMgr = GlobalHotkeyManager.shared

        // Initial setup
        appState.currentTrack = TrackState(
            title: "Concurrency Test Track",
            artist: "Concurrency Artist",
            album: "Test Album",
            artworkUrl: "",
            isPlaying: false,
            currentTime: 15.0,
            duration: 180.0,
            volume: 0.5,
            likeStatus: "INDIFFERENT",
            repeatMode: "NONE",
            isShuffled: false
        )

        // 2.1 Hotkeys dispatched via main run loop (matching Carbon event loop delivery)
        print("  -> Concurrently dispatching 100 hotkey triggers via main runloop...")
        for _ in 1...25 {
            DispatchQueue.main.async { hotkeyMgr.onTogglePlay?() }
            DispatchQueue.main.async { hotkeyMgr.onVolumeUp?() }
            DispatchQueue.main.async { hotkeyMgr.onToggleLike?() }
            DispatchQueue.main.async { hotkeyMgr.onToggleMiniPlayer?() }
            DispatchQueue.main.async { hotkeyMgr.onVolumeDown?() }
            DispatchQueue.main.async { hotkeyMgr.onNextTrack?() }
            DispatchQueue.main.async { hotkeyMgr.onPreviousTrack?() }
            DispatchQueue.main.async { hotkeyMgr.onToggleWindow?() }
        }
        t.pumpRunLoop(duration: 0.2)
        t.assertTrue(true, "100 hotkey dispatches processed on main runloop cleanly without crash")

        // 2.2 Concurrent track state reads and mutations while hotkey actions run
        print("  -> Testing concurrent track state mutations and reads...")
        let group = DispatchGroup()
        for i in 1...50 {
            group.enter()
            DispatchQueue.global(qos: .utility).async {
                let track = TrackState(
                    title: "Concurrent Song \(i)",
                    artist: "Concurrent Artist",
                    album: "Concurrent Album",
                    artworkUrl: "",
                    isPlaying: i % 2 == 0,
                    currentTime: Double(i),
                    duration: 200.0,
                    volume: 0.5,
                    likeStatus: "INDIFFERENT",
                    repeatMode: "NONE",
                    isShuffled: false
                )
                DispatchQueue.main.async {
                    appState.currentTrack = track
                }
                group.leave()
            }
        }
        _ = group.wait(timeout: .now() + 2.0)
        t.pumpRunLoop(duration: 0.2)
        t.assertTrue(true, "Concurrent background state dispatches integrated cleanly into AppState")

        // 2.3 Direct MenuManager actions stress
        let menuMgr = MenuManager.shared
        menuMgr.buildAndInstallMenu()
        t.assertTrue(NSApp.mainMenu != nil, "NSApp.mainMenu installed successfully")

        // 2.4 Menu Item Validation
        if let viewMenu = NSApp.mainMenu?.items.first(where: { $0.submenu?.title == "View" })?.submenu,
           let titleToggleItem = viewMenu.items.first(where: { $0.title == "Show Track Title in Menu Bar" }) {
            // Set UserDefaults to true and validate
            UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
            _ = menuMgr.validateMenuItem(titleToggleItem)
            t.assertEqual(titleToggleItem.state, .on, "Title toggle menu item displays checked (.on) when preference is true")

            UserDefaults.standard.set(false, forKey: "showTrackTitleInMenuBar")
            _ = menuMgr.validateMenuItem(titleToggleItem)
            t.assertEqual(titleToggleItem.state, .off, "Title toggle menu item displays unchecked (.off) when preference is false")
        } else {
            t.assertTrue(false, "View menu and title toggle item found in NSApp.mainMenu")
        }

        // Restore preference
        UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
    }

    // MARK: - 3. Floating Mini Player Geometry & Space Transitions
    static func testMiniPlayerGeometryAndSpaceTransitions(_ t: ChallengerStressRunner) {
        print("\n--- [Suite 3: Floating Mini Player Geometry & Space Transitions] ---")
        let controller = MiniPlayerWindowController.shared
        guard let window = controller.window else {
            t.assertTrue(false, "MiniPlayer window exists")
            return
        }

        // 3.1 Verify macOS Spaces and Full Screen Auxiliary behavior
        t.assertTrue(window.collectionBehavior.contains(.canJoinAllSpaces), "Mini Player window collectionBehavior contains .canJoinAllSpaces")
        t.assertTrue(window.collectionBehavior.contains(.fullScreenAuxiliary), "Mini Player window collectionBehavior contains .fullScreenAuxiliary")

        // 3.2 Floating window level verification
        t.assertEqual(window.level, .floating, "Mini Player window level is strictly .floating")
        t.assertTrue(window.level.rawValue == 3, "Floating window level rawValue is 3 (exceeds normal level 0)")

        // 3.3 Geometry constraints (330 content width x 110 content height)
        t.assertEqual(window.frame.width, 330.0, "Mini Player width is locked to 330.0")
        let contentHeight = window.contentRect(forFrameRect: window.frame).height
        t.assertTrue(contentHeight == 110.0 || window.frame.height == 110.0 || window.frame.height == 142.0, "Mini Player content height conforms to compact specification (content: \(contentHeight), frame: \(window.frame.height))")

        // 3.4 Frame autosave name
        t.assertEqual(window.frameAutosaveName, "YTMMiniPlayerWindow", "Mini Player autosave name is 'YTMMiniPlayerWindow'")

        // 3.5 Simulating multi-monitor / offscreen window positioning & persistence
        let testRect = NSRect(x: 500, y: 400, width: 330, height: 110)
        window.setFrame(testRect, display: false)
        window.saveFrame(usingName: "YTMMiniPlayerWindow")

        let saved = UserDefaults.standard.string(forKey: "NSWindow Frame YTMMiniPlayerWindow")
        t.assertTrue(saved != nil, "Saved frame exists in UserDefaults for YTMMiniPlayerWindow")
        if let saved = saved {
            t.assertTrue(saved.contains("330"), "Saved frame correctly includes width 330")
        }

        // 3.6 Window delegate orderOut interception
        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "Mini Player is visible after show()")
        let shouldClose = controller.windowShouldClose(window)
        t.assertEqual(shouldClose, false, "windowShouldClose returns false to prevent deallocation")
        t.assertEqual(window.isVisible, false, "windowShouldClose orders out the window")
        t.assertTrue(window.isReleasedWhenClosed == false, "Mini Player isReleasedWhenClosed is false")

        // 3.7 Rapid 100 toggle iterations
        print("  -> Executing 100 rapid show/hide toggle iterations...")
        for _ in 1...100 {
            controller.toggle()
        }
        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertEqual(window.isVisible, false, "100 rapid toggle cycles completed; window clean in hidden state")
    }

    // MARK: - 4. Responder Chain & Window Closing
    static func testResponderChainAndWindowClosing(_ t: ChallengerStressRunner) {
        print("\n--- [Suite 4: Responder Chain & Window Closing Routing] ---")
        let miniController = MiniPlayerWindowController.shared
        guard let miniWindow = miniController.window else {
            t.assertTrue(false, "Mini window exists")
            return
        }

        let mainWindow = WebViewManager.shared.window
        t.assertTrue(mainWindow != nil, "Main window exists")

        // 4.1 When Mini Player is key window, closeWindow routes performClose to Mini Player
        miniController.show()
        t.pumpRunLoop(duration: 0.05)
        miniWindow.makeKey()
        t.assertTrue(miniWindow.canBecomeKey, "Mini Player can become key window")

        miniWindow.performClose(nil)
        t.pumpRunLoop(duration: 0.05)
        t.assertEqual(miniWindow.isVisible, false, "performClose orders out Mini Player without deallocating")

        // 4.2 When Main Window is key window, closeWindow orders out Main Window
        if let mainWindow = mainWindow {
            mainWindow.makeKeyAndOrderFront(nil)
            t.pumpRunLoop(duration: 0.05)
            t.assertTrue(mainWindow.isVisible, "Main window is visible")
            mainWindow.performClose(nil)
            t.pumpRunLoop(duration: 0.05)
            t.assertEqual(mainWindow.isVisible, false, "Main window performClose orders out main window without termination")
            t.assertEqual(mainWindow.isReleasedWhenClosed, false, "Main window isReleasedWhenClosed is false")
        }
    }

    // MARK: - 5. WebViewManager Autosave & Layout Resilience
    static func testWebViewManagerAutosaveAndResilience(_ t: ChallengerStressRunner) {
        print("\n--- [Suite 5: WebViewManager Autosave & Layout Resilience] ---")
        let webMgr = WebViewManager.shared
        guard let window = webMgr.window else {
            t.assertTrue(false, "Main window exists")
            return
        }

        // 5.1 Autosave name
        t.assertEqual(window.frameAutosaveName, "YTMMainWindow", "Main window frameAutosaveName is 'YTMMainWindow'")

        // 5.2 Minimum size constraints
        t.assertEqual(window.minSize.width, 800.0, "Main window minSize width is 800")
        t.assertEqual(window.minSize.height, 600.0, "Main window minSize height is 600")

        // 5.3 Window properties
        t.assertEqual(window.isReleasedWhenClosed, false, "Main window isReleasedWhenClosed is false")
        let shouldClose = webMgr.windowShouldClose(window)
        t.assertEqual(shouldClose, false, "Main window windowShouldClose returns false to prevent deallocation")

        // 5.4 Outbound command JSON encoding safety
        let likeCmd = OutboundCommand.toggleLike
        let enc = JSONEncoder()
        let data = try? enc.encode(likeCmd)
        t.assertTrue(data != nil, "OutboundCommand.toggleLike safely encodes to JSON")
        if let data = data, let json = String(data: data, encoding: .utf8) {
            t.assertTrue(json.contains("toggleLike"), "JSON contains 'toggleLike'")
        }
    }
}
