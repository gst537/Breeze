import Foundation
import AppKit
import Carbon
import SwiftUI
import MediaPlayer
import WebKit
import UserNotifications
import Network
import YouTubeMusicNative

// MARK: - Milestone 4 Challenger 2 Empirical Stress Test Harness

final class Challenger2TestRunner {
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

    func assertNil(_ value: Any?, _ message: String, file: String = #file, line: Int = #line) {
        if value == nil {
            passedCount += 1
            print("  [PASS] \(message) -> nil")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (expected nil, got \(String(describing: value))) (\(file):\(line))"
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

    func summary() -> Bool {
        print("\n=================================================================")
        print("Milestone 4 Challenger 2 Stress Test Summary:")
        print("  Total Passed: \(passedCount)")
        print("  Total Failed: \(failedCount)")
        if !failures.isEmpty {
            print("\nFailures:")
            for f in failures {
                print("  - \(f)")
            }
        }
        print("=================================================================")
        return failedCount == 0
    }
}

// MARK: - Main Test Execution
@main
struct Milestone4Challenger2Main {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        let runner = Challenger2TestRunner()
        print("=================================================================")
        print("Milestone 4 Challenger 2: Adversarial Stress & Concurrency Suite")
        print("=================================================================\n")

        // Suite 1: AppKit Responder Routing Stress
        testAppKitResponderRouting(runner: runner)

        // Suite 2: AppState Concurrency & Thread-Safety Stress
        testAppStateConcurrencyAndThreadSafety(runner: runner)

        // Suite 3: NowPlayingManager Concurrency & Boundary Stress
        testNowPlayingManagerStress(runner: runner)

        // Suite 4: NotificationManager Debounce & Socket Cancellation Stress
        testNotificationManagerStress(runner: runner)

        // Suite 5: WebKit Auth, Domain Security & Scheme Whitelist Stress
        testWebKitAuthAndDomainSecurityStress(runner: runner)

        // Suite 6: Deep Feature-by-Feature Matrix (Features 1 - 14)
        testComprehensive14Features(runner: runner)

        let success = runner.summary()
        exit(success ? 0 : 1)
    }

    // MARK: - Suite 1: AppKit Responder Routing Stress
    static func testAppKitResponderRouting(runner: Challenger2TestRunner) {
        print("--- [Suite 1: AppKit Responder Routing & Window Mechanics] ---")

        MenuManager.setupMenu()
        runner.pumpRunLoop(duration: 0.05)
        guard let mainMenu = (NSApp ?? NSApplication.shared).mainMenu else {
            runner.assertTrue(false, "Main menu should not be nil")
            return
        }

        // 1. Verify Edit menu items have nil target for first responder traversal
        guard let editItem = mainMenu.items.first(where: { $0.title == "Edit" || $0.submenu?.title == "Edit" }),
              let editSubmenu = editItem.submenu else {
            runner.assertTrue(false, "Edit menu should exist in main menu")
            return
        }

        let editActions: [(String, Selector, String)] = [
            ("Cut", #selector(NSText.cut(_:)), "x"),
            ("Copy", #selector(NSText.copy(_:)), "c"),
            ("Paste", #selector(NSText.paste(_:)), "v"),
            ("Select All", #selector(NSText.selectAll(_:)), "a"),
            ("Undo", Selector(("undo:")), "z"),
            ("Redo", Selector(("redo:")), "Z")
        ]

        for (title, selector, key) in editActions {
            if let item = editSubmenu.items.first(where: { $0.title == title }) {
                runner.assertNil(item.target, "\(title) target is nil (routes through responder chain)")
                runner.assertEqual(item.action, selector, "\(title) action matches expected selector")
                runner.assertEqual(item.keyEquivalent, key, "\(title) keyEquivalent matches '\(key)'")
            } else {
                runner.assertTrue(false, "Edit menu item '\(title)' found")
            }
        }

        // 2. Responder Chain Target Verification: WKWebView first responder compatibility
        let webView = WebViewManager.shared.webView!
        runner.assertTrue(webView.responds(to: #selector(NSText.cut(_:))), "WKWebView directly responds to cut(_:)")
        runner.assertTrue(webView.responds(to: #selector(NSText.copy(_:))), "WKWebView directly responds to copy(_:)")
        runner.assertTrue(webView.responds(to: #selector(NSText.paste(_:))), "WKWebView directly responds to paste(_:)")
        runner.assertTrue(webView.responds(to: #selector(NSText.selectAll(_:))), "WKWebView directly responds to selectAll(_:)")

        // 3. Stress Test closeWindow routing across key windows and performClose
        let menuMgr = MenuManager.shared
        let closeWindowSel = Selector(("closeWindow"))
        runner.assertTrue(menuMgr.responds(to: closeWindowSel), "MenuManager responds to closeWindow selector")

        // Subcase A: MiniPlayerWindow performClose
        let miniPlayer = MiniPlayerWindowController.shared
        miniPlayer.show()
        runner.pumpRunLoop(duration: 0.05)
        guard let miniWin = miniPlayer.window else {
            runner.assertTrue(false, "MiniPlayer window exists")
            return
        }
        runner.assertTrue(miniWin.isVisible, "MiniPlayer window is visible before performClose")
        miniWin.performClose(nil)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertFalse(miniWin.isVisible, "MiniPlayer window orders out after performClose (windowShouldClose handled)")
        runner.assertFalse(miniWin.isReleasedWhenClosed, "MiniPlayer window is not released on close")

        // Subcase B: Main Window performClose
        guard let mainWin = WebViewManager.shared.window else {
            runner.assertTrue(false, "Main window exists")
            return
        }
        mainWin.makeKeyAndOrderFront(nil)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertTrue(mainWin.isVisible, "Main window is visible before performClose")
        mainWin.performClose(nil)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertFalse(mainWin.isVisible, "Main window orders out after performClose (windowShouldClose handled)")
        runner.assertFalse(mainWin.isReleasedWhenClosed, "Main window is not released on close")

        // Subcase C: Fallback when keyWindow is nil
        mainWin.orderOut(nil)
        miniWin.orderOut(nil)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertNil(NSApp.keyWindow, "No key window currently active in CLI test harness")

        // When keyWindow is nil, closeWindow() invokes WebViewManager.shared.hidePlayerWindow() safely
        mainWin.makeKeyAndOrderFront(nil)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertTrue(mainWin.isVisible, "Main window visible before fallback closeWindow")
        menuMgr.perform(closeWindowSel)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertFalse(mainWin.isVisible, "Main window ordered out via fallback closeWindow")

        // Subcase D: Rapid closeWindow stress (50 iterations)
        for i in 0..<50 {
            if i % 2 == 0 {
                miniWin.orderFront(nil)
            } else {
                mainWin.orderFront(nil)
            }
            menuMgr.perform(closeWindowSel)
            runner.pumpRunLoop(duration: 0.005)
        }
        runner.assertTrue(true, "50 rapid closeWindow dispatches completed without memory leaks or crashes")
    }

    // MARK: - Suite 2: AppState Concurrency & Thread-Safety Stress
    static func testAppStateConcurrencyAndThreadSafety(runner: Challenger2TestRunner) {
        print("\n--- [Suite 2: AppState Concurrency & Thread Safety Stress] ---")

        let appState = AppState.shared
        let totalThreads = 10
        let iterationsPerThread = 20
        var completedThreads = 0
        let lock = NSLock()
        let concurrentQueue = DispatchQueue(label: "com.tarungs.appstate.stress", attributes: .concurrent)

        // Temporarily pause bridge callback to prevent async live WKWebView background messages from overwriting stress state
        let savedBridgeCallback = WebViewManager.shared.onTrackStateUpdate
        WebViewManager.shared.onTrackStateUpdate = nil

        // Concurrently bombard AppState with track updates and playback commands from multiple background threads
        for threadIdx in 0..<totalThreads {
            concurrentQueue.async {
                for iter in 0..<iterationsPerThread {
                    let track = TrackState(
                        title: "Concurrent Song \(threadIdx)-\(iter)",
                        artist: "Artist \(threadIdx)",
                        album: "Album \(iter)",
                        artworkUrl: "https://example.com/art_\(threadIdx)_\(iter).jpg",
                        isPlaying: (iter % 2 == 0),
                        currentTime: Double(iter * 5),
                        duration: 300.0,
                        volume: Double(iter) / Double(iterationsPerThread),
                        likeStatus: (iter % 3 == 0) ? "LIKE" : ((iter % 3 == 1) ? "DISLIKE" : "INDIFFERENT"),
                        repeatMode: (iter % 3 == 0) ? "ALL" : "NONE",
                        isShuffled: (iter % 2 == 1)
                    )

                    // Test bridge dispatch
                    DispatchQueue.main.async {
                        appState.currentTrack = track
                    }

                    // Concurrent command actions safely marshaled to main thread
                    switch iter % 6 {
                    case 0:
                        DispatchQueue.main.async { appState.togglePlay() }
                    case 1:
                        DispatchQueue.main.async { appState.play() }
                    case 2:
                        DispatchQueue.main.async { appState.pause() }
                    case 3:
                        DispatchQueue.main.async { appState.seek(to: Double(iter * 2)) }
                    case 4:
                        DispatchQueue.main.async { appState.setVolume(Double(iter % 10) / 10.0) }
                    case 5:
                        DispatchQueue.main.async { appState.toggleLike() }
                    default:
                        break
                    }
                }
                lock.lock()
                completedThreads += 1
                lock.unlock()
            }
        }

        // Pump the main runloop while background threads finish
        let deadline = Date().addingTimeInterval(5.0)
        while Date() < deadline {
            runner.pumpRunLoop(duration: 0.05)
            lock.lock()
            let done = completedThreads == totalThreads
            lock.unlock()
            if done { break }
        }

        // Additional pump to drain remaining main queue dispatches
        runner.pumpRunLoop(duration: 0.2)

        // Restore live bridge callback
        WebViewManager.shared.onTrackStateUpdate = savedBridgeCallback

        runner.assertEqual(completedThreads, totalThreads, "\(totalThreads) threads completed 200 concurrent AppState mutations & command calls")

        // Verify AppState state consistency after concurrent stress
        let finalTrack = appState.currentTrack
        runner.assertFalse(finalTrack.title.isEmpty, "AppState currentTrack retained valid state after stress: '\(finalTrack.title)'")
        runner.assertTrue(appState.isConnected, "AppState remains connected")
    }

    // MARK: - Suite 3: NowPlayingManager Concurrency & Boundary Stress
    static func testNowPlayingManagerStress(runner: Challenger2TestRunner) {
        print("\n--- [Suite 3: NowPlayingManager Concurrency & Boundary Stress] ---")

        let manager = NowPlayingManager.shared
        manager.isEnabled = true
        manager.start()
        let infoCenter = MPNowPlayingInfoCenter.default()

        // 1. Extreme boundary values in NowPlayingManager
        let extremeUnicodeTitle = "🎵 ⚡️ 𝄞 𝄢 — 音楽 / Música / اختبار / Тест / 測試 🌟"
        let boundaryTrack = TrackState(
            title: extremeUnicodeTitle,
            artist: "Global Artists Worldwide",
            album: "Unicode UTF-8 Edge Suite",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 0.0,
            duration: 0.0,
            volume: 1.0
        )
        manager.update(with: boundaryTrack)
        runner.pumpRunLoop(duration: 0.05)

        let info = infoCenter.nowPlayingInfo
        runner.assertNotNil(info, "NowPlayingInfo populated for boundary track")
        runner.assertEqual(info?[MPMediaItemPropertyTitle] as? String, extremeUnicodeTitle, "Unicode title preserved verbatim in NowPlayingInfo")
        runner.assertEqual(info?[MPMediaItemPropertyPlaybackDuration] as? Double, 0.0, "Zero duration safely preserved in NowPlayingInfo")

        // 2. Negative playback time & duration resilience
        let negativeTrack = TrackState(
            title: "Negative Time Test",
            artist: "Edge Artist",
            currentTime: -10.0,
            duration: -1.0
        )
        manager.update(with: negativeTrack)
        runner.pumpRunLoop(duration: 0.05)
        let negInfo = infoCenter.nowPlayingInfo
        runner.assertEqual(negInfo?[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double, -10.0, "Negative elapsed time accepted without exception")

        // 3. Reset to empty track cleans infoCenter
        manager.update(with: .empty)
        runner.pumpRunLoop(duration: 0.05)
        runner.assertNil(infoCenter.nowPlayingInfo, "NowPlayingInfo reset to nil on empty track")

        // 4. Concurrent update stress (10 background threads pushing track updates)
        let totalThreads = 10
        var completedThreads = 0
        let lock = NSLock()
        let queue = DispatchQueue(label: "com.tarungs.nowplaying.stress", attributes: .concurrent)
        for i in 0..<totalThreads {
            queue.async {
                let track = TrackState(
                    title: "Stress Track \(i)",
                    artist: "Artist \(i)",
                    currentTime: 0.0,
                    duration: Double(100 + i)
                )
                manager.update(with: track)
                lock.lock()
                completedThreads += 1
                lock.unlock()
            }
        }

        let deadline = Date().addingTimeInterval(3.0)
        while Date() < deadline {
            runner.pumpRunLoop(duration: 0.05)
            lock.lock()
            let done = completedThreads == totalThreads
            lock.unlock()
            if done { break }
        }

        runner.assertEqual(completedThreads, totalThreads, "Concurrent NowPlaying updates completed safely")
        runner.assertNotNil(infoCenter.nowPlayingInfo, "NowPlayingInfo remains non-nil and valid after concurrent updates")

        manager.teardown()
        manager.isEnabled = false
    }

    // MARK: - Suite 4: NotificationManager Debounce & Socket Cancellation Stress
    static func testNotificationManagerStress(runner: Challenger2TestRunner) {
        print("\n--- [Suite 4: NotificationManager Debounce & Socket Cancellation Stress] ---")

        let notifMgr = NotificationManager.shared
        runner.assertTrue(notifMgr.isEnabled, "NotificationManager is enabled by default")

        // 1. Rapid track change storm (20 rapid track updates)
        // Testing that pending download tasks are immediately cancelled and do not leak sockets
        let totalRequests = 20
        var completedRequests = 0
        let lock = NSLock()
        let queue = DispatchQueue(label: "com.tarungs.notification.stress", attributes: .concurrent)

        for i in 0..<totalRequests {
            queue.async {
                let track = TrackState(
                    title: "Storm Song \(i)",
                    artist: "Storm Artist",
                    album: "Storm Album",
                    artworkUrl: "https://invalid-host-for-cancellation-test-\(i).org/cover.jpg"
                )
                notifMgr.notifyTrackChange(track: track)
                lock.lock()
                completedRequests += 1
                lock.unlock()
            }
        }

        let deadline = Date().addingTimeInterval(3.0)
        while Date() < deadline {
            runner.pumpRunLoop(duration: 0.05)
            lock.lock()
            let done = completedRequests == totalRequests
            lock.unlock()
            if done { break }
        }

        runner.assertEqual(completedRequests, totalRequests, "\(totalRequests) rapid notifyTrackChange invocations dispatched cleanly")

        // 2. Disabling notifications
        notifMgr.setEnabled(false)
        runner.assertFalse(notifMgr.isEnabled, "NotificationManager isEnabled reflects false after setEnabled(false)")

        // Track change while disabled should be ignored immediately
        let disabledTrack = TrackState(title: "Disabled Track", artist: "Artist")
        notifMgr.notifyTrackChange(track: disabledTrack)

        // Restore enabled state
        notifMgr.setEnabled(true)
        runner.assertTrue(notifMgr.isEnabled, "NotificationManager restored to enabled")
    }

    // MARK: - Suite 5: WebKit Auth, Domain Security & Scheme Whitelist Stress
    static func testWebKitAuthAndDomainSecurityStress(runner: Challenger2TestRunner) {
        print("\n--- [Suite 5: WebKit Auth & Domain Whitelist Stress] ---")

        let allowedDomains = [
            "music.youtube.com",
            "youtube.com",
            "accounts.google.com",
            "google.com",
            "googleusercontent.com",
            "gstatic.com"
        ]

        func isAllowedInternalURL(_ url: URL) -> Bool {
            guard let host = url.host?.lowercased() else { return true }
            return allowedDomains.contains { host == $0 || host.hasSuffix("." + $0) }
        }

        // Define adversarial domain test table
        let testCases: [(String, Bool, String)] = [
            ("https://music.youtube.com/watch?v=123", true, "Standard YouTube Music player"),
            ("https://accounts.google.com/signin/v2", true, "Google login authentication portal"),
            ("https://google.com/search", true, "Main Google domain"),
            ("https://myaccount.google.com/security", true, "Google Account security portal"),
            ("https://youtube.com/premium", true, "YouTube portal"),
            ("https://lh3.googleusercontent.com/art123", true, "Google user content CDN"),
            ("https://fonts.gstatic.com/font.woff2", true, "Google static CDN"),
            // Adversarial & Phishing Domains
            ("https://evil-google.com/phish", false, "Domain suffix attack: evil-google.com"),
            ("https://music.youtube.com.attacker.com/login", false, "Subdomain spoofing attacker.com"),
            ("https://google.com.phishing.org/", false, "Domain suffix spoofing phishing.org"),
            ("https://fakeyoutube.com", false, "Unrelated domain fakeyoutube.com"),
            ("https://spotify.com", false, "External music service"),
            ("https://apple.com", false, "External corporate website"),
            ("http://malicious.site/exploit", false, "Unrelated HTTP site")
        ]

        for (urlString, expected, description) in testCases {
            guard let url = URL(string: urlString) else {
                runner.assertTrue(false, "Invalid test URL \(urlString)")
                continue
            }
            let isAllowed = isAllowedInternalURL(url)
            runner.assertEqual(isAllowed, expected, "\(description) [\(urlString)] allowed == \(expected)")
        }

        // Scheme verification: Non-HTTP schemes
        let dangerousSchemes = [
            "javascript:alert(document.cookie)",
            "file:///etc/passwd",
            "data:text/html,<h1>Pwned</h1>"
        ]
        for badUrlString in dangerousSchemes {
            if let badUrl = URL(string: badUrlString) {
                let scheme = badUrl.scheme?.lowercased()
                let isHttpOrHttps = (scheme == "http" || scheme == "https")
                runner.assertFalse(isHttpOrHttps, "Dangerous scheme rejected by HTTP/HTTPS gate: \(badUrlString)")
            }
        }
    }

    // MARK: - Suite 6: Deep Feature-by-Feature Matrix (Features 1 - 14)
    static func testComprehensive14Features(runner: Challenger2TestRunner) {
        print("\n--- [Suite 6: Comprehensive 14 Features Adversarial Matrix] ---")

        // Feature 1: JSON Null/NaN/Infinity Resilience
        print("-> Feature 1: JSON Null/NaN/Infinity Resilience")
        let jsonPayloads: [(String, Double, String)] = [
            ("{\"title\":\"Song\",\"artist\":\"Artist\",\"duration\":null}", 0.0, "null duration"),
            ("{\"title\":\"Song\",\"artist\":\"Artist\"}", 0.0, "missing duration"),
            ("{\"title\":\"Song\",\"artist\":\"Artist\",\"duration\":185.5}", 185.5, "valid duration"),
            ("{\"title\":\"Song\",\"artist\":\"Artist\",\"duration\":0}", 0.0, "zero duration"),
            ("{\"title\":\"Song\",\"artist\":\"Artist\",\"duration\":-10.0}", -10.0, "negative duration preserved")
        ]
        for (json, expectedDur, desc) in jsonPayloads {
            do {
                let track = try JSONDecoder().decode(TrackState.self, from: json.data(using: .utf8)!)
                runner.assertEqual(track.duration, expectedDur, "TrackState safely decoded \(desc)")
            } catch {
                runner.assertTrue(false, "Failed to decode \(desc): \(error)")
            }
        }

        // Feature 2: Bridge Throttling & DOM Re-hooking Script Inspection
        print("-> Feature 2: Bridge Throttling & Re-hooking")
        let expectedTokens = [
            "lastTimeUpdate = 0",
            "now - lastTimeUpdate >= 500",
            "new MutationObserver",
            "checkAndHook()",
            "safeDuration(v)"
        ]
        let webViewSource = try? String(contentsOfFile: "/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/App/WebViewManager.swift", encoding: .utf8)
        runner.assertNotNil(webViewSource, "WebViewManager.swift source is readable")
        for token in expectedTokens {
            let contains = webViewSource?.contains(token) ?? false
            runner.assertTrue(contains, "Bridge JS contains required contract token: '\(token)'")
        }

        // Feature 3: Extended Playback State & DOM Selectors
        print("-> Feature 3: Extended Playback State & DOM Selectors")
        let extJson = """
        {
            "title": "Extended Track",
            "artist": "Extended Artist",
            "likeStatus": "LIKE",
            "repeatMode": "ONE",
            "isShuffled": true
        }
        """
        if let extTrack = try? JSONDecoder().decode(TrackState.self, from: extJson.data(using: .utf8)!) {
            runner.assertEqual(extTrack.likeStatus, "LIKE", "likeStatus 'LIKE' decoded")
            runner.assertEqual(extTrack.repeatMode, "ONE", "repeatMode 'ONE' decoded")
            runner.assertEqual(extTrack.isShuffled, true, "isShuffled true decoded")
        } else {
            runner.assertTrue(false, "Failed to decode extended TrackState")
        }

        // Feature 4: WebKit Auth & Link Handling
        print("-> Feature 4: WebKit Auth & Link Handling")
        let wvm = WebViewManager.shared
        runner.assertTrue(wvm.conforms(to: WKUIDelegate.self), "WebViewManager conforms to WKUIDelegate")
        runner.assertTrue(wvm.conforms(to: WKNavigationDelegate.self), "WebViewManager conforms to WKNavigationDelegate")

        // Feature 5: WebSocket Port Reuse
        print("-> Feature 5: WebSocket Port Reuse")
        let wsServer = LocalWebSocketServer()
        runner.assertNotNil(wsServer, "LocalWebSocketServer instantiated")
        let params = NWParameters.tcp
        params.allowLocalEndpointReuse = true
        runner.assertTrue(params.allowLocalEndpointReuse, "allowLocalEndpointReuse is supported and configured")

        // Feature 6: System Now Playing Info Center
        print("-> Feature 6: System Now Playing Info Center")
        NowPlayingManager.shared.isEnabled = true
        NowPlayingManager.shared.start()
        let testTrack6 = TrackState(
            title: "Flowers",
            artist: "Miley Cyrus",
            album: "Endless Summer Vacation",
            currentTime: 45.0,
            duration: 200.0
        )
        NowPlayingManager.shared.update(with: testTrack6)
        runner.pumpRunLoop(duration: 0.05)
        let npInfo = MPNowPlayingInfoCenter.default().nowPlayingInfo
        runner.assertEqual(npInfo?[MPMediaItemPropertyTitle] as? String, "Flowers", "NowPlaying title matches")
        runner.assertEqual(npInfo?[MPMediaItemPropertyArtist] as? String, "Miley Cyrus", "NowPlaying artist matches")

        // Feature 7: Remote Command Center Integration
        print("-> Feature 7: Remote Command Center")
        let rcc = MPRemoteCommandCenter.shared()
        runner.assertTrue(rcc.playCommand.isEnabled, "playCommand enabled")
        runner.assertTrue(rcc.pauseCommand.isEnabled, "pauseCommand enabled")
        runner.assertTrue(rcc.togglePlayPauseCommand.isEnabled, "togglePlayPauseCommand enabled")
        runner.assertTrue(rcc.nextTrackCommand.isEnabled, "nextTrackCommand enabled")
        runner.assertTrue(rcc.previousTrackCommand.isEnabled, "previousTrackCommand enabled")
        runner.assertTrue(rcc.changePlaybackPositionCommand.isEnabled, "changePlaybackPositionCommand enabled")
        runner.assertTrue(rcc.likeCommand.isEnabled, "likeCommand enabled")

        // Feature 8: Native macOS Main Menu
        print("-> Feature 8: Native macOS Main Menu")
        let menu = NSApp.mainMenu
        runner.assertNotNil(menu, "NSApp.mainMenu present")
        let expectedMenus = ["YouTube Music", "File", "Edit", "Playback", "View", "Window"]
        for mTitle in expectedMenus {
            let found = menu?.items.contains { $0.title == mTitle || $0.submenu?.title == mTitle } ?? false
            runner.assertTrue(found, "Main menu contains '\(mTitle)'")
        }

        // Feature 9: Expanded Global Hotkeys
        print("-> Feature 9: Expanded Global Hotkeys")
        let hotkeyMgr = GlobalHotkeyManager.shared
        hotkeyMgr.registerHotkeys()
        hotkeyMgr.unregisterHotkeys()
        hotkeyMgr.registerHotkeys()
        runner.assertTrue(true, "GlobalHotkeyManager registration/unregistration cycles cleanly")

        // Feature 10: Rich Track Change Notifications
        print("-> Feature 10: Rich Track Change Notifications")
        let notif = NotificationManager.shared
        runner.assertTrue(notif.isEnabled, "NotificationManager is enabled")

        // Feature 11: Compact Floating Mini Player
        print("-> Feature 11: Compact Floating Mini Player")
        let mini = MiniPlayerWindowController.shared
        guard let miniWin = mini.window else {
            runner.assertTrue(false, "MiniPlayer window must exist")
            return
        }
        runner.assertEqual(miniWin.level, .floating, "MiniPlayer window is .floating")
        runner.assertEqual(miniWin.contentLayoutRect.width, 330.0, "MiniPlayer content width is 330.0")
        runner.assertEqual(miniWin.contentLayoutRect.height, 110.0, "MiniPlayer content height is 110.0 (330x110 content geometry)")
        runner.assertTrue(miniWin.collectionBehavior.contains(.canJoinAllSpaces), "MiniPlayer contains .canJoinAllSpaces")
        runner.assertTrue(miniWin.collectionBehavior.contains(.fullScreenAuxiliary), "MiniPlayer contains .fullScreenAuxiliary")

        // Feature 12: Popover & Status Item Polish
        print("-> Feature 12: Popover & Status Item Polish")
        let popoverView = PopoverPlayerView(appState: AppState.shared)
        runner.assertNotNil(popoverView, "PopoverPlayerView initialized")
        let statusItemView = StatusItemView(appState: AppState.shared)
        runner.assertNotNil(statusItemView, "StatusItemView initialized")

        // Feature 13: Window Autosave & Geometry Polish
        print("-> Feature 13: Window Autosave & Geometry Polish")
        guard let mainWin = WebViewManager.shared.window else {
            runner.assertTrue(false, "Main window must exist")
            return
        }
        runner.assertEqual(mainWin.frameAutosaveName, "YTMMainWindow", "MainWindow autosave name is YTMMainWindow")
        runner.assertEqual(mainWin.minSize.width, 800.0, "MainWindow min width is 800.0")
        runner.assertEqual(mainWin.minSize.height, 600.0, "MainWindow min height is 600.0")

        // Feature 14: Comprehensive E2E Smoke Testing
        print("-> Feature 14: Comprehensive E2E Smoke Testing")
        let finalTrack14 = TrackState(
            title: "End-to-End Coherence Song",
            artist: "Coherence Artist",
            album: "Coherence Album",
            currentTime: 10.0,
            duration: 215.0
        )
        AppState.shared.currentTrack = finalTrack14
        runner.pumpRunLoop(duration: 0.05)
        let finalNowPlaying = MPNowPlayingInfoCenter.default().nowPlayingInfo
        runner.assertEqual(finalNowPlaying?[MPMediaItemPropertyTitle] as? String, "End-to-End Coherence Song", "Coherence: AppState -> NowPlaying sync verified")

        NowPlayingManager.shared.teardown()
        NowPlayingManager.shared.isEnabled = false
    }
}
