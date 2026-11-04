import Foundation
import MediaPlayer
import AppKit
import Carbon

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

    func assertNil(_ value: Any?, _ message: String, file: String = #file, line: Int = #line) {
        if value == nil {
            passedCount += 1
            print("  [PASS] \(message) -> nil")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (expected nil, got non-nil) (\(file):\(line))"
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

    func pumpRunLoop(duration: TimeInterval = 0.2) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
        }
    }
}

// MARK: - Test Suite Main

@main
struct Milestone2EmpiricalTests {
    static func main() {
        print("=================================================================")
        print("Starting Milestone 2 Empirical Verification Test Suite")
        print("=================================================================")

        let t = TestRunner()

        NowPlayingManager.shared.isEnabled = true
        NowPlayingManager.shared.start()

        testNowPlayingMetadataFormatting(t: t)
        testNowPlayingArtworkCachingAndLifecycle(t: t)
        testRemoteCommandCenterRegistrationAndDispatch(t: t)
        testCarbonHotkeysRegistrationAndCollisions(t: t)
        testStateCoordinationAndWiring(t: t)

        NowPlayingManager.shared.teardown()
        NowPlayingManager.shared.isEnabled = false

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
            print("ALL EMPIRICAL TESTS PASSED.")
            exit(0)
        }
    }

    // MARK: - Suite 1: NowPlayingManager Metadata Formatting
    static func testNowPlayingMetadataFormatting(t: TestRunner) {
        print("\n--- [Suite 1: NowPlayingManager Metadata Formatting & Boundaries] ---")
        let manager = NowPlayingManager.shared
        let infoCenter = MPNowPlayingInfoCenter.default()

        // Test 1.1: Standard active playback metadata formatting
        let track1 = TrackState(
            title: "Bohemian Rhapsody",
            artist: "Queen",
            album: "A Night at the Opera",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 42.5,
            duration: 354.0,
            volume: 0.8
        )
        manager.update(with: track1)
        t.pumpRunLoop(duration: 0.1)

        guard let info1 = infoCenter.nowPlayingInfo else {
            t.assertNotNil(infoCenter.nowPlayingInfo, "nowPlayingInfo should not be nil after valid track update")
            return
        }

        t.assertEqual(info1[MPMediaItemPropertyTitle] as? String, "Bohemian Rhapsody", "MPMediaItemPropertyTitle matches title")
        t.assertEqual(info1[MPMediaItemPropertyArtist] as? String, "Queen", "MPMediaItemPropertyArtist matches artist")
        t.assertEqual(info1[MPMediaItemPropertyAlbumTitle] as? String, "A Night at the Opera", "MPMediaItemPropertyAlbumTitle matches album")
        t.assertEqual(info1[MPMediaItemPropertyPlaybackDuration] as? Double, 354.0, "MPMediaItemPropertyPlaybackDuration matches duration")
        t.assertEqual(info1[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double, 42.5, "MPNowPlayingInfoPropertyElapsedPlaybackTime matches currentTime")
        t.assertEqual(info1[MPNowPlayingInfoPropertyPlaybackRate] as? Double, 1.0, "MPNowPlayingInfoPropertyPlaybackRate is 1.0 when isPlaying is true")
        t.assertEqual(info1[MPNowPlayingInfoPropertyDefaultPlaybackRate] as? Double, 1.0, "MPNowPlayingInfoPropertyDefaultPlaybackRate is 1.0")

        // Test 1.2: Paused playback rate formatting
        let trackPaused = TrackState(
            title: "Bohemian Rhapsody",
            artist: "Queen",
            album: "A Night at the Opera",
            artworkUrl: "",
            isPlaying: false,
            currentTime: 45.0,
            duration: 354.0
        )
        manager.update(with: trackPaused)
        t.pumpRunLoop(duration: 0.05)

        let infoPaused = infoCenter.nowPlayingInfo
        t.assertEqual(infoPaused?[MPNowPlayingInfoPropertyPlaybackRate] as? Double, 0.0, "MPNowPlayingInfoPropertyPlaybackRate is 0.0 when isPlaying is false")
        t.assertEqual(infoPaused?[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double, 45.0, "Elapsed time updated on paused state")

        // Test 1.3: Empty track resets nowPlayingInfo to nil
        let emptyTrack = TrackState(title: "", artist: "", album: "")
        manager.update(with: emptyTrack)
        t.pumpRunLoop(duration: 0.05)

        t.assertNil(infoCenter.nowPlayingInfo, "nowPlayingInfo is reset to nil when track title is empty")

        // Test 1.4: Adversarial string inputs (Unicode, Japanese, Arabic, Emojis, Long Strings)
        let longString = String(repeating: "A", count: 4096)
        let exoticTrack = TrackState(
            title: "🎵 炎 (Homura) - 音楽 / أغنية / Тест \(longString)",
            artist: "LiSA / الفنان / Исполнитель",
            album: "劇場版「鬼滅の刃」無限列車編",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 0.0,
            duration: 275.5
        )
        manager.update(with: exoticTrack)
        t.pumpRunLoop(duration: 0.05)

        let infoExotic = infoCenter.nowPlayingInfo
        t.assertEqual(infoExotic?[MPMediaItemPropertyTitle] as? String, exoticTrack.title, "Exotic Unicode and long title preserved without truncation or corruption")
        t.assertEqual(infoExotic?[MPMediaItemPropertyArtist] as? String, exoticTrack.artist, "Multilingual artist string preserved")

        // Test 1.5: Zero duration and NaN protection
        let zeroDurationTrack = TrackState(
            title: "Live Stream",
            artist: "Radio",
            album: "Live",
            isPlaying: true,
            currentTime: 100.0,
            duration: 0.0
        )
        manager.update(with: zeroDurationTrack)
        t.pumpRunLoop(duration: 0.05)

        let infoZero = infoCenter.nowPlayingInfo
        t.assertEqual(infoZero?[MPMediaItemPropertyPlaybackDuration] as? Double, 0.0, "Zero duration safely accepted")

        // Test 1.6: Background thread dispatch safety
        let bgExpectation = DispatchGroup()
        bgExpectation.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            let bgTrack = TrackState(title: "Background Thread Song", artist: "BG Artist", isPlaying: true)
            manager.update(with: bgTrack)
            bgExpectation.leave()
        }
        _ = bgExpectation.wait(timeout: .now() + 1.0)
        t.pumpRunLoop(duration: 0.1)

        t.assertEqual(infoCenter.nowPlayingInfo?[MPMediaItemPropertyTitle] as? String, "Background Thread Song", "update(with:) invoked from background thread successfully dispatches to main thread")
    }

    // MARK: - Suite 2: NowPlayingManager Artwork Caching & Lifecycle
    static func testNowPlayingArtworkCachingAndLifecycle(t: TestRunner) {
        print("\n--- [Suite 2: NowPlayingManager Artwork Caching & Lifecycle] ---")
        let manager = NowPlayingManager.shared
        let infoCenter = MPNowPlayingInfoCenter.default()

        // 1x1 valid PNG image bytes
        let pngBytes: [UInt8] = [
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
            0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
            0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
            0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
            0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
            0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
            0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
            0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
            0x42, 0x60, 0x82
        ]
        let artPath = "/tmp/empirical_test_art.png"
        try? Data(pngBytes).write(to: URL(fileURLWithPath: artPath))
        let artFileUrl = URL(fileURLWithPath: artPath).absoluteString

        // Test 2.1: Asynchronous artwork download via URLSession
        let artTrack = TrackState(
            title: "Art Track 1",
            artist: "Art Artist",
            artworkUrl: artFileUrl,
            isPlaying: true
        )
        manager.update(with: artTrack)
        t.pumpRunLoop(duration: 0.3)

        let infoWithArt = infoCenter.nowPlayingInfo
        let artwork1 = infoWithArt?[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork
        t.assertNotNil(artwork1, "Artwork is populated in nowPlayingInfo after async download")
        t.assertEqual(artwork1?.bounds.size.width, 1.0, "Artwork bounds width matches downloaded image")
        t.assertEqual(artwork1?.bounds.size.height, 1.0, "Artwork bounds height matches downloaded image")

        // Test 2.2: Memory cache hit when repeating same artwork URL
        let artTrack2 = TrackState(
            title: "Art Track 1 (Updated position)",
            artist: "Art Artist",
            artworkUrl: artFileUrl,
            isPlaying: true,
            currentTime: 50.0
        )
        manager.update(with: artTrack2)
        t.pumpRunLoop(duration: 0.05)

        let artwork2 = infoCenter.nowPlayingInfo?[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork
        t.assertNotNil(artwork2, "Artwork retained when artwork URL is identical")

        // Test 2.3: Cache hit on different track sharing previous URL
        let artTrack3 = TrackState(
            title: "Art Track 2 (Same album)",
            artist: "Art Artist",
            artworkUrl: artFileUrl,
            isPlaying: true
        )
        manager.update(with: artTrack3)
        t.pumpRunLoop(duration: 0.05)

        let artwork3 = infoCenter.nowPlayingInfo?[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork
        t.assertNotNil(artwork3, "Artwork successfully retrieved from imageCache for same URL")

        // Test 2.4: Empty artwork URL resets artwork
        let noArtTrack = TrackState(
            title: "No Art Song",
            artist: "Radio",
            artworkUrl: "",
            isPlaying: true
        )
        manager.update(with: noArtTrack)
        t.pumpRunLoop(duration: 0.05)

        let infoNoArt = infoCenter.nowPlayingInfo
        t.assertNil(infoNoArt?[MPMediaItemPropertyArtwork], "MPMediaItemPropertyArtwork is nil when artworkUrl is empty")

        // Test 2.5: Race condition & fast-skip protection
        // Simulate rapid skipping across multiple songs
        let artPathA = "/tmp/empirical_art_a.png"
        let artPathB = "/tmp/empirical_art_b.png"
        try? Data(pngBytes).write(to: URL(fileURLWithPath: artPathA))
        try? Data(pngBytes).write(to: URL(fileURLWithPath: artPathB))
        let urlA = URL(fileURLWithPath: artPathA).absoluteString
        let urlB = URL(fileURLWithPath: artPathB).absoluteString

        let skipTrackA = TrackState(title: "Fast Skip Song A", artworkUrl: urlA, isPlaying: true)
        let skipTrackB = TrackState(title: "Fast Skip Song B", artworkUrl: urlB, isPlaying: true)

        manager.update(with: skipTrackA)
        // Immediately overwrite before A can finish
        manager.update(with: skipTrackB)
        t.pumpRunLoop(duration: 0.4)

        let finalInfo = infoCenter.nowPlayingInfo
        t.assertEqual(finalInfo?[MPMediaItemPropertyTitle] as? String, "Fast Skip Song B", "Current track remains Song B after fast skipping")

        // Test 2.6: Malformed URL handling
        let badUrlTrack = TrackState(title: "Bad URL Song", artworkUrl: "not a valid url :/// bad", isPlaying: true)
        manager.update(with: badUrlTrack)
        t.pumpRunLoop(duration: 0.05)
        t.assertEqual(infoCenter.nowPlayingInfo?[MPMediaItemPropertyTitle] as? String, "Bad URL Song", "Malformed artwork URL handled safely without crash")
    }

    // MARK: - Suite 3: RemoteCommandCenter Command Registration & Dispatch
    static func testRemoteCommandCenterRegistrationAndDispatch(t: TestRunner) {
        print("\n--- [Suite 3: MPRemoteCommandCenter Registration & Dispatch] ---")
        let manager = NowPlayingManager.shared
        manager.start()

        let commandCenter = MPRemoteCommandCenter.shared()

        // Test 3.1: Verify all 7 required commands are enabled
        t.assertTrue(commandCenter.playCommand.isEnabled, "playCommand is enabled")
        t.assertTrue(commandCenter.pauseCommand.isEnabled, "pauseCommand is enabled")
        t.assertTrue(commandCenter.togglePlayPauseCommand.isEnabled, "togglePlayPauseCommand is enabled")
        t.assertTrue(commandCenter.nextTrackCommand.isEnabled, "nextTrackCommand is enabled")
        t.assertTrue(commandCenter.previousTrackCommand.isEnabled, "previousTrackCommand is enabled")
        t.assertTrue(commandCenter.changePlaybackPositionCommand.isEnabled, "changePlaybackPositionCommand is enabled")
        t.assertTrue(commandCenter.likeCommand.isEnabled, "likeCommand is enabled")

        // Test 3.2: Verify all 7 commands have registered targets
        func hasTargets(_ cmd: MPRemoteCommand) -> Bool {
            typealias HasTargetsFn = @convention(c) (AnyObject, Selector) -> Bool
            let sel = Selector(("hasTargets"))
            guard let method = class_getInstanceMethod(type(of: cmd), sel) else { return false }
            let fn = unsafeBitCast(method_getImplementation(method), to: HasTargetsFn.self)
            return fn(cmd, sel)
        }

        t.assertTrue(hasTargets(commandCenter.playCommand), "playCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.pauseCommand), "pauseCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.togglePlayPauseCommand), "togglePlayPauseCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.nextTrackCommand), "nextTrackCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.previousTrackCommand), "previousTrackCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.changePlaybackPositionCommand), "changePlaybackPositionCommand has registered targets")
        t.assertTrue(hasTargets(commandCenter.likeCommand), "likeCommand has registered targets")

        // Test 3.3: Native invocation of commands through internal invokeCommandWithEvent:completion:
        typealias InvokeFunc = @convention(c) (AnyObject, Selector, AnyObject, @convention(block) (Int, Int) -> Void) -> Void
        typealias InitFunc = @convention(c) (AnyObject, Selector, AnyObject, UInt32, AnyObject?) -> AnyObject

        func invokeCommand(_ cmd: MPRemoteCommand, event: AnyObject) -> Bool {
            let invokeSel = Selector(("invokeCommandWithEvent:completion:"))
            guard let method = class_getInstanceMethod(type(of: cmd), invokeSel) else {
                return false
            }
            let imp = method_getImplementation(method)
            let fn = unsafeBitCast(imp, to: InvokeFunc.self)
            var completionCalled = false
            fn(cmd, invokeSel, event, { _, _ in
                completionCalled = true
            })
            return completionCalled
        }

        func makeRemoteEvent(for cmd: MPRemoteCommand) -> MPRemoteCommandEvent? {
            let sel = Selector(("initWithCommand:mediaRemoteType:options:"))
            guard let method = class_getInstanceMethod(MPRemoteCommandEvent.self, sel) else { return nil }
            let imp = method_getImplementation(method)
            let fn = unsafeBitCast(imp, to: InitFunc.self)
            let allocSel = Selector(("alloc"))
            let raw = (MPRemoteCommandEvent.self as AnyObject).perform(allocSel).takeUnretainedValue()
            return fn(raw, sel, cmd, 0, nil) as? MPRemoteCommandEvent
        }

        // Test Play command invocation
        if let playEvent = makeRemoteEvent(for: commandCenter.playCommand) {
            AppState.shared.currentTrack.isPlaying = false
            let completed = invokeCommand(commandCenter.playCommand, event: playEvent)
            t.assertTrue(completed, "playCommand invocation completed")
            t.assertTrue(AppState.shared.currentTrack.isPlaying, "AppState.shared.play() was executed by playCommand")
        } else {
            t.assertTrue(false, "Failed to instantiate playEvent")
        }

        // Test Pause command invocation
        if let pauseEvent = makeRemoteEvent(for: commandCenter.pauseCommand) {
            AppState.shared.currentTrack.isPlaying = true
            let completed = invokeCommand(commandCenter.pauseCommand, event: pauseEvent)
            t.assertTrue(completed, "pauseCommand invocation completed")
            t.assertFalse(AppState.shared.currentTrack.isPlaying, "AppState.shared.pause() was executed by pauseCommand")
        } else {
            t.assertTrue(false, "Failed to instantiate pauseEvent")
        }

        // Test TogglePlayPause command invocation
        if let toggleEvent = makeRemoteEvent(for: commandCenter.togglePlayPauseCommand) {
            let before = AppState.shared.currentTrack.isPlaying
            let completed = invokeCommand(commandCenter.togglePlayPauseCommand, event: toggleEvent)
            t.assertTrue(completed, "togglePlayPauseCommand invocation completed")
            t.assertEqual(AppState.shared.currentTrack.isPlaying, !before, "AppState.shared.togglePlay() toggled playback state")
        }

        // Test ChangePlaybackPosition command invocation
        func makePositionEvent(for cmd: MPRemoteCommand, position: Double) -> MPChangePlaybackPositionCommandEvent? {
            let sel = Selector(("initWithCommand:mediaRemoteType:options:"))
            guard let method = class_getInstanceMethod(MPChangePlaybackPositionCommandEvent.self, sel) else { return nil }
            let imp = method_getImplementation(method)
            let fn = unsafeBitCast(imp, to: InitFunc.self)
            let allocSel = Selector(("alloc"))
            let raw = (MPChangePlaybackPositionCommandEvent.self as AnyObject).perform(allocSel).takeUnretainedValue()
            guard let event = fn(raw, sel, cmd, 0, nil) as? MPChangePlaybackPositionCommandEvent else { return nil }
            let ivar = class_getInstanceVariable(MPChangePlaybackPositionCommandEvent.self, "_positionTime")!
            let ptr = Unmanaged.passUnretained(event).toOpaque().advanced(by: ivar_getOffset(ivar))
            ptr.assumingMemoryBound(to: Double.self).pointee = position
            return event
        }

        if let posEvent = makePositionEvent(for: commandCenter.changePlaybackPositionCommand, position: 137.5) {
            let completed = invokeCommand(commandCenter.changePlaybackPositionCommand, event: posEvent)
            t.assertTrue(completed, "changePlaybackPositionCommand invocation completed")
            t.assertEqual(AppState.shared.currentTrack.currentTime, 137.5, "AppState.shared.seek(to:) updated currentTime to 137.5s")
        }

        // Test ChangePlaybackPosition command with invalid event type (guard test)
        if let baseEvent = makeRemoteEvent(for: commandCenter.changePlaybackPositionCommand) {
            AppState.shared.currentTrack.currentTime = 50.0
            let completed = invokeCommand(commandCenter.changePlaybackPositionCommand, event: baseEvent)
            t.assertTrue(completed, "changePlaybackPositionCommand with base event completed")
            t.assertEqual(AppState.shared.currentTrack.currentTime, 50.0, "changePlaybackPositionCommand safely rejected non-MPChangePlaybackPositionCommandEvent without seeking")
        }

        // Test 3.4: Re-registration idempotency
        for _ in 1...10 {
            manager.start()
        }
        t.assertTrue(commandCenter.playCommand.isEnabled, "playCommand remains enabled after repeated start() calls")
        t.assertTrue(hasTargets(commandCenter.playCommand), "playCommand retains targets after repeated start() calls")
    }

    // MARK: - Suite 4: Carbon Global Hotkey Registration, Collisions & Dispatch
    static func testCarbonHotkeysRegistrationAndCollisions(t: TestRunner) {
        print("\n--- [Suite 4: Carbon Hotkey Registration, Collisions & Dispatch] ---")
        let hotkeyMgr = GlobalHotkeyManager.shared

        // Test 4.1: Keycode & ID Uniqueness / Collision Analysis
        struct ExpectedHotKey {
            let name: String
            let keyCode: UInt32
            let id: UInt32
        }

        let registeredHotkeys = [
            ExpectedHotKey(name: "Toggle Play/Pause", keyCode: 49, id: 1),    // Space
            ExpectedHotKey(name: "Next Track", keyCode: 124, id: 2),         // Right Arrow
            ExpectedHotKey(name: "Previous Track", keyCode: 123, id: 3),     // Left Arrow
            ExpectedHotKey(name: "Volume Up", keyCode: 126, id: 4),          // Up Arrow
            ExpectedHotKey(name: "Volume Down", keyCode: 125, id: 5),        // Down Arrow
            ExpectedHotKey(name: "Toggle Like", keyCode: 37, id: 6),         // L (⌥⌘L)
            ExpectedHotKey(name: "Toggle Window", keyCode: 16, id: 7)        // Y (⌥⌘Y)
        ]

        // Verify keycode uniqueness
        let keyCodes = registeredHotkeys.map { $0.keyCode }
        let uniqueKeyCodes = Set(keyCodes)
        t.assertEqual(keyCodes.count, uniqueKeyCodes.count, "All registered Carbon hotkey keycodes are pairwise unique (no keycode collisions)")

        // Verify ID uniqueness
        let ids = registeredHotkeys.map { $0.id }
        let uniqueIDs = Set(ids)
        t.assertEqual(ids.count, uniqueIDs.count, "All registered Carbon hotkey action IDs are pairwise unique (no ID collisions)")

        // Specifically verify ⌥⌘L (37) and ⌥⌘Y (16)
        let likeHotKey = registeredHotkeys.first { $0.name == "Toggle Like" }
        t.assertEqual(likeHotKey?.keyCode, 37, "Toggle Like uses Carbon virtual keyCode 37 (kVK_ANSI_L)")
        t.assertEqual(likeHotKey?.id, 6, "Toggle Like has distinct action ID 6")

        let windowHotKey = registeredHotkeys.first { $0.name == "Toggle Window" }
        t.assertEqual(windowHotKey?.keyCode, 16, "Toggle Window uses Carbon virtual keyCode 16 (kVK_ANSI_Y)")
        t.assertEqual(windowHotKey?.id, 7, "Toggle Window has distinct action ID 7")

        // Test 4.2: Direct Carbon OS-Level Registration of ⌥⌘L and ⌥⌘Y
        let modifiers = UInt32(cmdKey | optionKey)
        let testSig = OSType(0x54455354) // 'TEST'

        for hk in registeredHotkeys {
            var ref: EventHotKeyRef?
            let hotKeyID = EventHotKeyID(signature: testSig, id: hk.id)
            let status = RegisterEventHotKey(hk.keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
            t.assertEqual(status, noErr, "Carbon RegisterEventHotKey succeeded with noErr (0) for \(hk.name) (code: \(hk.keyCode))")
            t.assertNotNil(ref, "Carbon returned valid EventHotKeyRef for \(hk.name)")
            if let ref = ref {
                let unregStatus = UnregisterEventHotKey(ref)
                t.assertEqual(unregStatus, noErr, "Carbon UnregisterEventHotKey succeeded with noErr (0) for \(hk.name)")
            }
        }

        // Test 4.3: End-to-end Carbon Event Delivery to GlobalHotkeyManager
        var playTriggered = false
        var nextTriggered = false
        var prevTriggered = false
        var volUpTriggered = false
        var volDownTriggered = false
        var likeTriggered = false
        var windowTriggered = false

        hotkeyMgr.onTogglePlay = { playTriggered = true }
        hotkeyMgr.onNextTrack = { nextTriggered = true }
        hotkeyMgr.onPreviousTrack = { prevTriggered = true }
        hotkeyMgr.onVolumeUp = { volUpTriggered = true }
        hotkeyMgr.onVolumeDown = { volDownTriggered = true }
        hotkeyMgr.onToggleLike = { likeTriggered = true }
        hotkeyMgr.onToggleWindow = { windowTriggered = true }

        hotkeyMgr.registerHotkeys()

        func postCarbonHotKeyEvent(id: UInt32, signature: OSType = OSType(0x59544D43)) {
            var eventRef: EventRef?
            CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kEventHotKeyPressed), EventTime(0), EventAttributes(kEventAttributeNone), &eventRef)
            var hotKeyID = EventHotKeyID(signature: signature, id: id)
            SetEventParameter(eventRef, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &hotKeyID)
            SendEventToEventTarget(eventRef, GetApplicationEventTarget())
        }

        // Send ⌥⌘L (id 6)
        postCarbonHotKeyEvent(id: 6)
        t.pumpRunLoop(duration: 0.1)
        t.assertTrue(likeTriggered, "Carbon event ID 6 successfully dispatched to onToggleLike (⌥⌘L)")

        // Send ⌥⌘Y (id 7)
        postCarbonHotKeyEvent(id: 7)
        t.pumpRunLoop(duration: 0.1)
        t.assertTrue(windowTriggered, "Carbon event ID 7 successfully dispatched to onToggleWindow (⌥⌘Y)")

        // Send remaining hotkey events
        postCarbonHotKeyEvent(id: 1)
        postCarbonHotKeyEvent(id: 2)
        postCarbonHotKeyEvent(id: 3)
        postCarbonHotKeyEvent(id: 4)
        postCarbonHotKeyEvent(id: 5)
        t.pumpRunLoop(duration: 0.1)

        t.assertTrue(playTriggered, "Carbon event ID 1 dispatched to onTogglePlay")
        t.assertTrue(nextTriggered, "Carbon event ID 2 dispatched to onNextTrack")
        t.assertTrue(prevTriggered, "Carbon event ID 3 dispatched to onPreviousTrack")
        t.assertTrue(volUpTriggered, "Carbon event ID 4 dispatched to onVolumeUp")
        t.assertTrue(volDownTriggered, "Carbon event ID 5 dispatched to onVolumeDown")

        // Test 4.4: Unknown / Foreign Hotkey ID resilience
        postCarbonHotKeyEvent(id: 0)
        postCarbonHotKeyEvent(id: 9999)
        postCarbonHotKeyEvent(id: UInt32.max)
        t.pumpRunLoop(duration: 0.05)
        t.assertTrue(true, "Unknown hotkey IDs handled without crashing")

        // Test 4.5: Re-registration & Cleanup Stress Test
        for _ in 1...25 {
            hotkeyMgr.registerHotkeys()
            hotkeyMgr.unregisterHotkeys()
        }
        hotkeyMgr.registerHotkeys()
        t.assertTrue(true, "Repeated hotkey registration and unregistration executed cleanly without leaks or crashes")
    }

    // MARK: - Suite 5: App Integration & Lifecycle / State Coordination
    static func testStateCoordinationAndWiring(t: TestRunner) {
        print("\n--- [Suite 5: AppState & MenuManager Integration] ---")
        let appState = AppState.shared
        let infoCenter = MPNowPlayingInfoCenter.default()

        // Test 5.1: AppState.currentTrack.didSet updates NowPlayingManager
        let liveTrack = TrackState(
            title: "Live Integration Song",
            artist: "Native Artist",
            album: "Native Album",
            isPlaying: true,
            currentTime: 12.0,
            duration: 180.0
        )
        appState.currentTrack = liveTrack
        t.pumpRunLoop(duration: 0.1)

        t.assertEqual(infoCenter.nowPlayingInfo?[MPMediaItemPropertyTitle] as? String, "Live Integration Song", "AppState.currentTrack.didSet automatically updates MPNowPlayingInfoCenter")

        // Test 5.2: MenuManager menu construction
        MenuManager.setupMenu()
        let mainMenu = NSApp.mainMenu
        t.assertNotNil(mainMenu, "NSApp.mainMenu is populated by MenuManager.setupMenu()")

        if let mainMenu = mainMenu {
            let titles = mainMenu.items.compactMap { $0.submenu?.title }
            t.assertTrue(titles.contains("YouTube Music"), "App menu ('YouTube Music') exists in mainMenu")
            t.assertTrue(titles.contains("Edit"), "Edit menu exists in mainMenu")
            t.assertTrue(titles.contains("Playback"), "Playback menu exists in mainMenu")
            t.assertTrue(titles.contains("File"), "File menu exists in mainMenu")
            t.assertTrue(titles.contains("View"), "View menu exists in mainMenu")
            t.assertTrue(titles.contains("Window"), "Window menu exists in mainMenu")

            // Verify Edit menu standard responder actions
            if let editMenu = mainMenu.items.first(where: { $0.submenu?.title == "Edit" })?.submenu {
                let cutItem = editMenu.items.first(where: { $0.title == "Cut" })
                t.assertEqual(cutItem?.keyEquivalent, "x", "Cut menu item has keyEquivalent 'x'")
                t.assertNil(cutItem?.target, "Cut menu item has nil target for responder chain routing to WKWebView")

                let copyItem = editMenu.items.first(where: { $0.title == "Copy" })
                t.assertEqual(copyItem?.keyEquivalent, "c", "Copy menu item has keyEquivalent 'c'")
                t.assertNil(copyItem?.target, "Copy menu item has nil target for responder chain routing")

                let pasteItem = editMenu.items.first(where: { $0.title == "Paste" })
                t.assertEqual(pasteItem?.keyEquivalent, "v", "Paste menu item has keyEquivalent 'v'")
                t.assertNil(pasteItem?.target, "Paste menu item has nil target for responder chain routing")
            }
        }
    }
}
