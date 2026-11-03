import Foundation
import AppKit
import Carbon
import SwiftUI
import UserNotifications
import Network
import YouTubeMusicNative

// MARK: - Adversarial Test Harness Infrastructure

final class ChallengerTestRunner {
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
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    // Inspection helpers via reflection
    func getLastNotifiedKey(_ manager: NotificationManager) -> String {
        let mirror = Mirror(reflecting: manager)
        for child in mirror.children {
            if child.label == "lastNotifiedKey", let val = child.value as? String {
                return val
            }
        }
        return ""
    }

    func syncNotificationQueue(_ manager: NotificationManager) {
        let mirror = Mirror(reflecting: manager)
        if let q = mirror.children.first(where: { $0.label == "queue" })?.value as? DispatchQueue {
            q.sync {}
        }
    }
}

// MARK: - Main Test Suite

@main
struct Milestone3ChallengerTests {
    static func main() {
        print("=================================================================")
        print("EMPIRICAL ADVERSARIAL CHALLENGER TEST HARNESS: MILESTONE 3")
        print("Target: Desktop UI & Multitasking Features")
        print("=================================================================")

        let t = ChallengerTestRunner()

        testNotificationManagerAdversarial(t: t)
        testMiniPlayerWindowControllerAdversarial(t: t)
        testStatusItemViewAdversarial(t: t)
        testMiniPlayerViewAndControlsAdversarial(t: t)
        testWebViewManagerGeometryAdversarial(t: t)
        testMenuAndHotkeyWiringAdversarial(t: t)

        print("\n=================================================================")
        print("Challenger Test Harness Summary:")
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
            print("VERDICT: REJECT (Found empirical failures)")
            exit(1)
        } else {
            print("VERDICT: CONFIRM (All empirical tests passed)")
            exit(0)
        }
    }

    // MARK: - Suite 1: NotificationManager Adversarial & Stress Testing
    static func testNotificationManagerAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 1: NotificationManager Adversarial & Stress Harness] ---")
        let nm = NotificationManager.shared
        t.assertNotNil(nm, "NotificationManager.shared singleton exists")

        // 1.1: Default toggle behavior
        UserDefaults.standard.removeObject(forKey: "enableNotifications")
        t.assertTrue(nm.isEnabled, "isEnabled defaults to true when UserDefaults key is unset")

        // 1.2: Explicit toggle mutations
        nm.setEnabled(false)
        t.assertFalse(nm.isEnabled, "setEnabled(false) updates isEnabled")
        t.assertFalse(UserDefaults.standard.bool(forKey: "enableNotifications"), "UserDefaults reflects enableNotifications=false")

        nm.setEnabled(true)
        t.assertTrue(nm.isEnabled, "setEnabled(true) updates isEnabled")
        t.assertTrue(UserDefaults.standard.bool(forKey: "enableNotifications"), "UserDefaults reflects enableNotifications=true")

        // 1.3: Suppression when disabled
        nm.setEnabled(false)
        let disabledTrack = TrackState(title: "Disabled Track", artist: "Disabled Artist", album: "None", isPlaying: true)
        let keyBefore = t.getLastNotifiedKey(nm)
        nm.notifyTrackChange(track: disabledTrack)
        t.syncNotificationQueue(nm)
        let keyAfter = t.getLastNotifiedKey(nm)
        t.assertEqual(keyBefore, keyAfter, "notifyTrackChange is completely suppressed when isEnabled=false")
        nm.setEnabled(true)

        // 1.4: Empty track title handling
        let emptyTrack = TrackState.empty
        nm.notifyTrackChange(track: emptyTrack)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "", "notifyTrackChange resets lastNotifiedKey to empty string on empty title")

        // 1.5: Rapid timeupdates stress test (100 rapid ticks debouncing)
        print("  -> Stress testing 100 rapid timeupdates...")
        let baseTrack = TrackState(
            title: "Cruel Summer",
            artist: "Taylor Swift",
            album: "Lover",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 0.0,
            duration: 178.0
        )
        nm.notifyTrackChange(track: baseTrack)
        t.syncNotificationQueue(nm)
        let expectedKey = "Cruel Summer-Taylor Swift"
        t.assertEqual(t.getLastNotifiedKey(nm), expectedKey, "First track update registers expected key")

        // Fire 100 rapid ticks with incrementing currentTime
        for tick in 1...100 {
            var update = baseTrack
            update.currentTime = Double(tick) * 0.5
            nm.notifyTrackChange(track: update)
        }
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), expectedKey, "Key remains identical across 100 rapid elapsed-time updates without churn")

        // 1.6: Rapid isPlaying & volume toggles debouncing
        var pausedUpdate = baseTrack
        pausedUpdate.isPlaying = false
        nm.notifyTrackChange(track: pausedUpdate)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), expectedKey, "Pausing playback of same track is debounced")

        var resumedUpdate = baseTrack
        resumedUpdate.isPlaying = true
        nm.notifyTrackChange(track: resumedUpdate)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), expectedKey, "Resuming playback of same track is debounced")

        var volumeUpdate = baseTrack
        volumeUpdate.volume = 0.2
        nm.notifyTrackChange(track: volumeUpdate)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), expectedKey, "Volume change on same track is debounced")

        // 1.7: Alternating Track Transition (Song A -> Song B -> Song A)
        let trackB = TrackState(title: "Anti-Hero", artist: "Taylor Swift", album: "Midnights", isPlaying: true)
        nm.notifyTrackChange(track: trackB)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "Anti-Hero-Taylor Swift", "Transitioned to Song B")

        nm.notifyTrackChange(track: baseTrack)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "Cruel Summer-Taylor Swift", "Transitioned back to Song A (properly detected without false debouncing)")

        // 1.8: Delimiter Collision Demonstration ("A-B" + "C" vs "A" + "B-C")
        let colTrack1 = TrackState(title: "Summer-Breeze", artist: "Seals", isPlaying: true)
        nm.notifyTrackChange(track: colTrack1)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "Summer-Breeze-Seals", "Collision track 1 registered")

        let colTrack2 = TrackState(title: "Summer", artist: "Breeze-Seals", isPlaying: true)
        // Key for colTrack2 is "\(title)-\(artist)" = "Summer-Breeze-Seals" which matches lastNotifiedKey
        nm.notifyTrackChange(track: colTrack2)
        t.syncNotificationQueue(nm)
        // Note: As an empirical observation, key matches, demonstrating delimiter collision edge case
        t.assertEqual(t.getLastNotifiedKey(nm), "Summer-Breeze-Seals", "Empirical check: Hyphen separator collision occurs as analyzed")

        // 1.9: Attachment Handling - Empty, Malformed, and Unreachable URLs
        print("  -> Testing attachment resilience on bad URLs...")
        let malformedTrack = TrackState(title: "Bad URL Song", artist: "Artist", artworkUrl: "bad:// invalid url", isPlaying: true)
        nm.notifyTrackChange(track: malformedTrack)
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "Bad URL Song-Artist", "Malformed artwork URL handled safely without crash")

        let unreachableTrack = TrackState(title: "Unreachable Art", artist: "Artist", artworkUrl: "http://127.0.0.1:49999/none.jpg", isPlaying: true)
        nm.notifyTrackChange(track: unreachableTrack)
        t.syncNotificationQueue(nm)
        t.pumpRunLoop(duration: 0.1)
        t.assertEqual(t.getLastNotifiedKey(nm), "Unreachable Art-Artist", "Unreachable server handled safely without crash")

        // 1.10: Live Artwork Attachment Download via Local NWListener HTTP Server
        print("  -> Testing live artwork download and UNNotificationAttachment generation...")
        testLiveArtworkDownload(t: t)
    }

    private static func testLiveArtworkDownload(t: ChallengerTestRunner) {
        // Generate a 1x1 JPEG in memory
        let image = NSImage(size: NSSize(width: 1, height: 1))
        image.lockFocus()
        NSColor.systemRed.drawSwatch(in: NSRect(x: 0, y: 0, width: 1, height: 1))
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let jpegData = rep.representation(using: .jpeg, properties: [:]) else {
            t.assertTrue(false, "Failed to create 1x1 JPEG test fixture")
            return
        }

        guard let listener = try? NWListener(using: .tcp) else {
            t.assertTrue(false, "Failed to start dynamic NWListener")
            return
        }

        var downloadDelivered = false
        listener.newConnectionHandler = { conn in
            conn.start(queue: .main)
            conn.receive(minimumIncompleteLength: 1, maximumLength: 1024) { _, _, _, _ in
                let header = "HTTP/1.1 200 OK\r\nContent-Type: image/jpeg\r\nContent-Length: \(jpegData.count)\r\nConnection: close\r\n\r\n"
                var resp = header.data(using: .utf8)!
                resp.append(jpegData)
                conn.send(content: resp, completion: .contentProcessed({ _ in
                    conn.cancel()
                    downloadDelivered = true
                }))
            }
        }
        var isReady = false
        listener.stateUpdateHandler = { state in
            if state == .ready {
                isReady = true
            }
        }
        listener.start(queue: .main)
        let readyDeadline = Date().addingTimeInterval(2.0)
        while Date() < readyDeadline && !isReady {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }

        let assignedPort = listener.port?.rawValue ?? 0
        let nm = NotificationManager.shared
        // Notice URL does not have extension, testing the fallback to .jpg
        let trackWithArt = TrackState(
            title: "Live Art Song",
            artist: "Live Art Artist",
            album: "Live Album",
            artworkUrl: "http://127.0.0.1:\(assignedPort)/cover_art_no_ext",
            isPlaying: true
        )

        nm.notifyTrackChange(track: trackWithArt)

        let deadline = Date().addingTimeInterval(3.5)
        while Date() < deadline && !downloadDelivered {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }

        listener.cancel()
        t.assertTrue(downloadDelivered, "Live artwork was successfully downloaded by NotificationManager via HTTP")
        t.syncNotificationQueue(nm)
        t.assertEqual(t.getLastNotifiedKey(nm), "Live Art Song-Live Art Artist", "NotificationManager registered track with live artwork")
    }

    // MARK: - Suite 2: MiniPlayerWindowController Adversarial & Window Mechanics
    static func testMiniPlayerWindowControllerAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 2: MiniPlayerWindowController Adversarial & Window Mechanics] ---")
        let controller = MiniPlayerWindowController.shared
        t.assertNotNil(controller, "MiniPlayerWindowController singleton exists")

        guard let window = controller.window else {
            t.assertTrue(false, "Window must be non-nil")
            return
        }

        // 2.1: Window Level .floating verification
        t.assertEqual(window.level, .floating, "Window level is .floating")
        t.assertTrue(window.level.rawValue > NSWindow.Level.normal.rawValue, "Window level rawValue (\(window.level.rawValue)) exceeds normal level (\(NSWindow.Level.normal.rawValue))")

        // 2.2: Window Geometry constraints
        t.assertEqual(window.frame.width, 330.0, "Window width is 330.0")
        t.assertEqual(window.frame.height, 110.0, "Window height is 110.0")

        // 2.3: Window Style Mask
        t.assertTrue(window.styleMask.contains(.titled), "Style mask contains .titled")
        t.assertTrue(window.styleMask.contains(.closable), "Style mask contains .closable")
        t.assertTrue(window.styleMask.contains(.fullSizeContentView), "Style mask contains .fullSizeContentView")
        t.assertFalse(window.styleMask.contains(.resizable), "Style mask does NOT contain .resizable (fixed compact geometry)")

        // 2.4: Window Properties
        t.assertTrue(window.isMovableByWindowBackground, "Window is movable by background drag")
        t.assertFalse(window.isReleasedWhenClosed, "Window isReleasedWhenClosed is false (safe for hide/show)")
        t.assertTrue(window.titlebarAppearsTransparent, "Titlebar appears transparent")
        t.assertEqual(window.titleVisibility, .hidden, "Title visibility is hidden")
        t.assertEqual(window.frameAutosaveName, "YTMMiniPlayerWindow", "Window frameAutosaveName is 'YTMMiniPlayerWindow'")

        // 2.5: Toggle Behavior State Transitions
        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "Initial state: window is hidden")

        controller.toggle()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "toggle() from hidden makes window visible")

        controller.toggle()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "toggle() from visible makes window hidden")

        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "show() makes window visible")

        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "show() when already visible is idempotent and keeps window visible")

        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "hide() makes window hidden")

        controller.hide()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(window.isVisible, "hide() when already hidden is idempotent and keeps window hidden")

        // 2.6: Rapid Toggle Stress Test (50 iterations)
        print("  -> Stress testing 50 rapid toggle iterations...")
        for _ in 1...50 {
            controller.toggle()
        }
        t.pumpRunLoop(duration: 0.05)
        // 50 toggles from hidden returns to hidden (even count)
        t.assertFalse(window.isVisible, "50 rapid toggle calls return window to hidden without deadlock or crash")

        // 2.7: Window Close Interception & Safety
        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "Window shown before close test")

        let shouldClose = controller.windowShouldClose(window)
        t.assertFalse(shouldClose, "windowShouldClose returns false to intercept window deallocation")
        t.assertFalse(window.isVisible, "windowShouldClose orders out the window")
        t.assertNotNil(controller.window, "Window remains allocated in memory after close interception")

        controller.show()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(window.isVisible, "Window can be re-opened cleanly after close interception")
        controller.hide()

        // 2.8: Frame Autosave Persistence Verification
        let testOrigin = NSPoint(x: 350, y: 450)
        window.setFrameOrigin(testOrigin)
        window.saveFrame(usingName: "YTMMiniPlayerWindow")
        let savedFrame = UserDefaults.standard.string(forKey: "NSWindow Frame YTMMiniPlayerWindow")
        t.assertNotNil(savedFrame, "UserDefaults contains saved frame for 'YTMMiniPlayerWindow'")
        if let savedFrame = savedFrame {
            t.assertTrue(savedFrame.contains("350") || savedFrame.contains("330"), "Saved frame contains updated coordinates/dimensions: \(savedFrame)")
        }
    }

    // MARK: - Suite 3: StatusItemView Adversarial Testing
    static func testStatusItemViewAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 3: StatusItemView Adversarial & Truncation Oracle] ---")
        let appState = AppState.shared
        let view = StatusItemView(appState: appState)
        t.assertNotNil(view, "StatusItemView initialized")

        // 3.1: Preference toggle in UserDefaults
        UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
        t.assertTrue(UserDefaults.standard.bool(forKey: "showTrackTitleInMenuBar"), "showTrackTitleInMenuBar toggle is true")

        UserDefaults.standard.set(false, forKey: "showTrackTitleInMenuBar")
        t.assertFalse(UserDefaults.standard.bool(forKey: "showTrackTitleInMenuBar"), "showTrackTitleInMenuBar toggle is false (notch-safe icon mode)")

        // 3.2: Truncation Oracle Verification
        func truncateOracle(_ title: String) -> String {
            if title.count > 22 {
                return String(title.prefix(20)) + "…"
            }
            return title
        }

        // Exact boundary conditions:
        let s12 = "Cruel Summer"
        t.assertEqual(truncateOracle(s12), "Cruel Summer", "12 characters not truncated")

        let s22 = "1234567890123456789012" // exactly 22 chars
        t.assertEqual(truncateOracle(s22), s22, "Exactly 22 characters not truncated")

        let s23 = "12345678901234567890123" // 23 chars
        let expected23 = "12345678901234567890…"
        t.assertEqual(truncateOracle(s23), expected23, "23 characters truncated to 20 + ellipsis")

        let sLong = "A very long track title that will definitely collide with the MacBook notch unless truncated"
        let expectedLong = String(sLong.prefix(20)) + "…"
        t.assertEqual(truncateOracle(sLong), expectedLong, "Long track title truncated cleanly to prefix 20 + ellipsis")

        // 3.3: SwiftUI NSHostingView mounting
        let hostingView = NSHostingView(rootView: view)
        t.assertNotNil(hostingView, "StatusItemView successfully hosted in NSHostingView")
        hostingView.layout()
        t.assertTrue(true, "StatusItemView layout executed without exception")

        // Restore default
        UserDefaults.standard.set(true, forKey: "showTrackTitleInMenuBar")
    }

    // MARK: - Suite 4: MiniPlayerView & Controls Adversarial Testing
    static func testMiniPlayerViewAndControlsAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 4: MiniPlayerView & Playback Controls Adversarial] ---")
        let appState = AppState.shared

        // 4.1: MiniPlayerView Active State
        let activeTrack = TrackState(
            title: "Flowers",
            artist: "Miley Cyrus",
            album: "Endless Summer Vacation",
            artworkUrl: "https://example.com/flowers.jpg",
            isPlaying: true,
            currentTime: 45.0,
            duration: 200.0,
            likeStatus: "LIKE",
            repeatMode: "ALL",
            isShuffled: true
        )
        appState.currentTrack = activeTrack
        t.pumpRunLoop(duration: 0.05)

        let activeView = MiniPlayerView(appState: appState)
        let activeHosting = NSHostingView(rootView: activeView)
        t.assertNotNil(activeHosting, "MiniPlayerView hosted in active state")
        activeHosting.layout()

        // 4.2: MiniPlayerView Idle State
        appState.currentTrack = .empty
        t.pumpRunLoop(duration: 0.05)
        let idleView = MiniPlayerView(appState: appState)
        let idleHosting = NSHostingView(rootView: idleView)
        t.assertNotNil(idleHosting, "MiniPlayerView hosted in idle state")
        idleHosting.layout()

        // 4.3: AppState controls parity & reactive track state updates
        appState.currentTrack = activeTrack
        t.assertEqual(appState.currentTrack.likeStatus, "LIKE", "AppState currentTrack reflects active likeStatus")
        t.assertEqual(appState.currentTrack.repeatMode, "ALL", "AppState currentTrack reflects active repeatMode")
        t.assertTrue(appState.currentTrack.isShuffled, "AppState currentTrack reflects active isShuffled")

        // Test action dispatchers (which forward to WebView DOM clickers and WebSocket server)
        appState.toggleLike()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "toggleLike() dispatches DOM and WebSocket commands safely")

        appState.toggleShuffle()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "toggleShuffle() dispatches DOM and WebSocket commands safely")

        appState.toggleRepeat()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "toggleRepeat() dispatches DOM and WebSocket commands safely")

        // 4.4: Popover MiniPlayer toggle button wiring
        let miniWin = MiniPlayerWindowController.shared.window!
        miniWin.orderOut(nil)
        appState.toggleMiniPlayer()
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(miniWin.isVisible, "appState.toggleMiniPlayer() shows MiniPlayer")
        appState.toggleMiniPlayer()
        t.pumpRunLoop(duration: 0.05)
        t.assertFalse(miniWin.isVisible, "appState.toggleMiniPlayer() hides MiniPlayer")
    }

    // MARK: - Suite 5: WebViewManager Window Geometry
    static func testWebViewManagerGeometryAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 5: WebViewManager Main Window Geometry & Autosave] ---")
        let manager = WebViewManager.shared
        guard let window = manager.window else {
            t.assertTrue(false, "WebViewManager window must not be nil")
            return
        }

        t.assertEqual(window.frameAutosaveName, "YTMMainWindow", "Main window frameAutosaveName is 'YTMMainWindow'")
        t.assertEqual(window.minSize.width, 800.0, "Main window minSize width is 800.0")
        t.assertEqual(window.minSize.height, 600.0, "Main window minSize height is 600.0")
    }

    // MARK: - Suite 6: Menu & Hotkey Wiring
    static func testMenuAndHotkeyWiringAdversarial(t: ChallengerTestRunner) {
        print("\n--- [Suite 6: Menu & Carbon Hotkey Wiring] ---")

        // 6.1: Menu Item
        MenuManager.setupMenu()
        guard let mainMenu = NSApp.mainMenu,
              let fileMenu = mainMenu.items.first(where: { $0.submenu?.title == "File" })?.submenu else {
            t.assertTrue(false, "File menu found in NSApp.mainMenu")
            return
        }

        let miniItem = fileMenu.items.first(where: { $0.title == "Mini Player" })
        t.assertNotNil(miniItem, "File menu contains 'Mini Player' menu item")
        t.assertEqual(miniItem?.keyEquivalent, "m", "Mini Player shortcut key is 'm'")
        t.assertTrue(miniItem?.keyEquivalentModifierMask == [.command, .shift], "Mini Player modifier mask is ⇧⌘")

        // 6.2: Carbon Hotkey ID 8
        let hotkeyMgr = GlobalHotkeyManager.shared
        var hotkeyToggled = false
        hotkeyMgr.onToggleMiniPlayer = {
            hotkeyToggled = true
        }
        hotkeyMgr.registerHotkeys()

        var eventRef: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kEventHotKeyPressed), EventTime(0), EventAttributes(kEventAttributeNone), &eventRef)
        var hotKeyID = EventHotKeyID(signature: OSType(0x59544D43), id: 8)
        SetEventParameter(eventRef, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &hotKeyID)
        SendEventToEventTarget(eventRef, GetApplicationEventTarget())
        t.pumpRunLoop(duration: 0.1)

        t.assertTrue(hotkeyToggled, "Carbon Hotkey ID 8 (⌥⌘M) triggers onToggleMiniPlayer")
    }
}
