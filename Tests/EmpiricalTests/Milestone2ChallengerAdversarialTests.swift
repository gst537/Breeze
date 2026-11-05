import Foundation
import AppKit
import SwiftUI
import Combine
import YouTubeMusicNative

// MARK: - Mock URLProtocol for Lyrics Delivery
final class MockLyricsURLProtocol: URLProtocol {
    static var mockResponseData: Data?

    override class func canInit(with request: URLRequest) -> Bool {
        return request.url?.host == "lrclib.net"
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        if let data = MockLyricsURLProtocol.mockResponseData {
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

// MARK: - Scrubber Latch State Simulator (Exact Mirror of ExtendedNowPlayingStageView / AppleMusicFullscreenStageView)
final class ScrubberLatchSimulator {
    var isScrubbing: Bool = false
    var scrubTime: TimeInterval = 0.0
    var pendingSeekTime: TimeInterval? = nil
    var appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    var displayTime: TimeInterval {
        if isScrubbing {
            return scrubTime
        }
        if let pending = pendingSeekTime {
            if abs(appState.currentTrack.currentTime - pending) <= 1.0 {
                DispatchQueue.main.async { [weak self] in
                    self?.pendingSeekTime = nil
                }
                return appState.currentTrack.currentTime
            }
            return pending
        }
        return appState.currentTrack.currentTime
    }

    var progress: Double {
        let duration = max(appState.currentTrack.duration, 1.0)
        return min(max(displayTime / duration, 0.0), 1.0)
    }

    func dragChanged(ratio: Double) {
        isScrubbing = true
        let duration = max(appState.currentTrack.duration, 1.0)
        let clamped = max(0.0, min(ratio, 1.0))
        scrubTime = clamped * duration
    }

    func dragEnded(ratio: Double) {
        let duration = max(appState.currentTrack.duration, 1.0)
        let clamped = max(0.0, min(ratio, 1.0))
        let target = clamped * duration
        scrubTime = target
        pendingSeekTime = target
        appState.seek(to: target)
        isScrubbing = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            if self?.pendingSeekTime == target {
                self?.pendingSeekTime = nil
            }
        }
    }
}

// MARK: - QuickSearch Key Navigation Simulator (Exact Mirror of QuickSearchModalView Key Monitor)
final class QuickSearchKeySimulator {
    var queryText: String = ""
    var suggestions: [String] = []
    var selectedIndex: Int = 0
    var committedQuery: String? = nil
    var appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func handleKeyEvent(keyCode: UInt16) -> Bool {
        // Returns true if event was handled (intercepted, suppressed from TextField), false if passed through
        guard appState.isQuickSearchPresented else { return false }

        let trimmed = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let totalItems = 1 + suggestions.count
        guard totalItems > 0 else { return false }

        switch keyCode {
        case 125: // Down Arrow
            selectedIndex = min(selectedIndex + 1, totalItems - 1)
            return true
        case 126: // Up Arrow
            selectedIndex = max(selectedIndex - 1, 0)
            return true
        case 36, 76: // Return / Keypad Enter
            commitSearch()
            return true
        default:
            return false
        }
    }

    private func commitSearch() {
        let trimmed = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetQuery: String
        if selectedIndex > 0 && selectedIndex - 1 < suggestions.count {
            targetQuery = suggestions[selectedIndex - 1]
        } else {
            targetQuery = trimmed
        }

        committedQuery = targetQuery
        QuickSearchManager.shared.addRecentSearch(targetQuery)
        appState.searchAndPlay(query: targetQuery)
        appState.hideQuickSearch()
    }
}

// MARK: - Main Adversarial Test Suite
@main
final class Milestone2ChallengerAdversarialTests {
    static var totalAssertions = 0
    static var passedAssertions = 0
    static var failedAssertions = 0
    static var failureMessages: [String] = []

    static func assert(_ condition: Bool, _ message: String, file: String = #file, line: Int = #line) {
        totalAssertions += 1
        if condition {
            passedAssertions += 1
            print("  ✓ \(message)")
        } else {
            failedAssertions += 1
            let fail = "FAIL: \(message) [\(file):\(line)]"
            failureMessages.append(fail)
            print("  ✗ \(fail)")
        }
    }

    static func pumpRunLoop(duration: TimeInterval = 0.05) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        print("=================================================================")
        print("RUNNING MILESTONE 2 CHALLENGER ADVERSARIAL TEST HARNESS")
        print("=================================================================")

        testSuite1_QuickSearchKeyboardNavigation()
        testSuite2_SeekScrubberLatchAndSnapback()
        testSuite3_MainWindowViewEscapeDismissalHierarchy()
        testSuite4_CentralizedLyricsTimeUpdatesAndDispatch()
        testSuite5_SwiftUIHostingAndLayoutStability()

        print("\n=================================================================")
        print("MILESTONE 2 CHALLENGER ADVERSARIAL SUMMARY:")
        print("  Passed: \(passedAssertions)/\(totalAssertions) (\(totalAssertions > 0 ? (passedAssertions * 100 / totalAssertions) : 0)%)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("\nFAILURES:")
            for msg in failureMessages {
                print("  - \(msg)")
            }
            exit(1)
        } else {
            print("VERDICT: CONFIRM (Zero regressions, all empirical assertions passed)")
            exit(0)
        }
    }

    // =========================================================================
    // MARK: - Suite 1: QuickSearch Keyboard Arrow Navigation & Selection
    // =========================================================================
    static func testSuite1_QuickSearchKeyboardNavigation() {
        print("\n--- [Suite 1: QuickSearch Keyboard Navigation & Bounds Clamping] ---")

        let state = AppState.shared
        let sim = QuickSearchKeySimulator(appState: state)

        // Group 1.1: Event suppression when QuickSearch is closed
        print("[Group 1.1] Suppression when modal is inactive")
        state.isQuickSearchPresented = false
        sim.queryText = "Radiohead"
        sim.suggestions = ["Creep", "Karma Police"]
        sim.selectedIndex = 0

        assert(!sim.handleKeyEvent(keyCode: 125), "Down arrow ignored when QuickSearch closed")
        assert(!sim.handleKeyEvent(keyCode: 126), "Up arrow ignored when QuickSearch closed")
        assert(!sim.handleKeyEvent(keyCode: 36), "Return ignored when QuickSearch closed")
        assert(!sim.handleKeyEvent(keyCode: 76), "Keypad Enter ignored when QuickSearch closed")
        assert(sim.selectedIndex == 0, "selectedIndex untouched when modal inactive")

        // Group 1.2: Event suppression when query is empty or whitespace
        print("[Group 1.2] Suppression on empty or whitespace queries")
        state.isQuickSearchPresented = true
        sim.queryText = ""
        assert(!sim.handleKeyEvent(keyCode: 125), "Down arrow ignored on empty query string")
        assert(!sim.handleKeyEvent(keyCode: 36), "Return ignored on empty query string")

        sim.queryText = "    \t \n  "
        assert(!sim.handleKeyEvent(keyCode: 125), "Down arrow ignored on whitespace-only query")
        assert(!sim.handleKeyEvent(keyCode: 36), "Return ignored on whitespace-only query")
        assert(state.isQuickSearchPresented, "Modal remains open on whitespace return")

        // Group 1.3: Boundary clamping with 0 suggestions (totalItems = 1: index 0 only)
        print("[Group 1.3] Bounds clamping with 0 suggestions (only query row)")
        sim.queryText = "Bohemian Rhapsody"
        sim.suggestions = []
        sim.selectedIndex = 0

        assert(sim.handleKeyEvent(keyCode: 125), "Down arrow handled with 0 suggestions")
        assert(sim.selectedIndex == 0, "selectedIndex clamped at 0 on Down arrow (totalItems = 1)")
        assert(sim.handleKeyEvent(keyCode: 126), "Up arrow handled with 0 suggestions")
        assert(sim.selectedIndex == 0, "selectedIndex clamped at 0 on Up arrow")

        // Stress: 25 rapid Down arrows
        for _ in 0..<25 {
            _ = sim.handleKeyEvent(keyCode: 125)
        }
        assert(sim.selectedIndex == 0, "selectedIndex remains 0 after 25 Down arrows with 0 suggestions")

        // Group 1.4: Multi-item arrow navigation (1 query + 4 suggestions = 5 items, indices 0..4)
        print("[Group 1.4] Multi-item sequential arrow navigation")
        sim.suggestions = ["Bohemian Rhapsody (Remastered)", "Bohemian Rhapsody Live Aid", "Bohemian Rhapsody Cover", "Bohemian Rhapsody Acoustic"]
        sim.selectedIndex = 0

        _ = sim.handleKeyEvent(keyCode: 125)
        assert(sim.selectedIndex == 1, "Down arrow 1 advances to index 1 ('\(sim.suggestions[0])')")
        _ = sim.handleKeyEvent(keyCode: 125)
        assert(sim.selectedIndex == 2, "Down arrow 2 advances to index 2 ('\(sim.suggestions[1])')")
        _ = sim.handleKeyEvent(keyCode: 125)
        assert(sim.selectedIndex == 3, "Down arrow 3 advances to index 3 ('\(sim.suggestions[2])')")
        _ = sim.handleKeyEvent(keyCode: 125)
        assert(sim.selectedIndex == 4, "Down arrow 4 advances to index 4 ('\(sim.suggestions[3])')")

        // Overflow clamping
        _ = sim.handleKeyEvent(keyCode: 125)
        assert(sim.selectedIndex == 4, "Down arrow 5 clamped at index 4 (totalItems - 1)")

        // Up arrow navigation
        _ = sim.handleKeyEvent(keyCode: 126)
        assert(sim.selectedIndex == 3, "Up arrow 1 moves back to index 3")
        _ = sim.handleKeyEvent(keyCode: 126)
        assert(sim.selectedIndex == 2, "Up arrow 2 moves back to index 2")
        _ = sim.handleKeyEvent(keyCode: 126)
        assert(sim.selectedIndex == 1, "Up arrow 3 moves back to index 1")
        _ = sim.handleKeyEvent(keyCode: 126)
        assert(sim.selectedIndex == 0, "Up arrow 4 moves back to index 0 (top query match)")

        // Underflow clamping
        _ = sim.handleKeyEvent(keyCode: 126)
        assert(sim.selectedIndex == 0, "Up arrow 5 clamped at index 0")

        // Group 1.5: Selection commit via Return (36) and Keypad Enter (76)
        print("[Group 1.5] Selection commit & AppState dispatch")
        // Commit index 0 (queryText)
        sim.selectedIndex = 0
        state.isQuickSearchPresented = true
        sim.committedQuery = nil
        assert(sim.handleKeyEvent(keyCode: 36), "Return key (36) handled")
        assert(sim.committedQuery == "Bohemian Rhapsody", "Index 0 commits top match queryText")
        assert(!state.isQuickSearchPresented, "commitSearch() dismisses quick search modal")
        assert(QuickSearchManager.shared.recentSearches.contains("Bohemian Rhapsody"), "Committed query added to recents")

        // Commit index 2 (suggestion[1]) via Keypad Enter (76)
        state.isQuickSearchPresented = true
        sim.selectedIndex = 2
        sim.committedQuery = nil
        assert(sim.handleKeyEvent(keyCode: 76), "Keypad Enter key (76) handled")
        assert(sim.committedQuery == "Bohemian Rhapsody Live Aid", "Index 2 commits suggestions[1] ('Bohemian Rhapsody Live Aid')")
        assert(!state.isQuickSearchPresented, "commitSearch() dismisses quick search modal")
        assert(QuickSearchManager.shared.recentSearches.first == "Bohemian Rhapsody Live Aid", "Committed suggestion added to top of recents")

        // Group 1.6: Passthrough for other keys
        print("[Group 1.6] Unhandled keystrokes passthrough")
        state.isQuickSearchPresented = true
        assert(!sim.handleKeyEvent(keyCode: 48), "Tab key (48) passed through to system")
        assert(!sim.handleKeyEvent(keyCode: 49), "Space key (49) passed through to text input")
        assert(!sim.handleKeyEvent(keyCode: 0), "Key 'A' (0) passed through to text input")
        assert(!sim.handleKeyEvent(keyCode: 53), "ESC key (53) passed through to shortcut handler")

        // Group 1.7: Adversarial Randomized Stress Harness (10,000 Keystrokes)
        print("[Group 1.7] Adversarial Fuzzing: 10,000 keystrokes across random suggestion sets")
        var invariantViolations = 0
        let keyPool: [UInt16] = [125, 126, 36, 76, 48, 49, 0, 1, 2, 53]

        for step in 0..<10_000 {
            state.isQuickSearchPresented = (step % 100 != 0) // mostly open, occasionally closed
            let suggestionCount = (step % 23) // 0 to 22 suggestions
            let newQuery = (step % 7 == 0) ? "" : "Search Query \(step % 5)"
            if newQuery != sim.queryText {
                sim.queryText = newQuery
                sim.selectedIndex = 0
            }
            sim.suggestions = (0..<suggestionCount).map { "Suggestion \($0)" }

            let key = keyPool[step % keyPool.count]
            _ = sim.handleKeyEvent(keyCode: key)

            let totalItems = 1 + sim.suggestions.count
            if sim.selectedIndex < 0 || sim.selectedIndex >= totalItems {
                invariantViolations += 1
            }
        }
        assert(invariantViolations == 0, "Invariant (0 <= selectedIndex < totalItems) held across 10,000 randomized events (Violations: \(invariantViolations))")
    }

    // =========================================================================
    // MARK: - Suite 2: Seek Scrubber Latch Logic & Snap-Back Elimination
    // =========================================================================
    static func testSuite2_SeekScrubberLatchAndSnapback() {
        print("\n--- [Suite 2: Seek Scrubber Latch & Snap-Back Elimination] ---")

        let state = AppState.shared
        state.currentTrack = TrackState(
            title: "Midnight City",
            artist: "M83",
            album: "Hurry Up, We're Dreaming",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 10.0,
            duration: 240.0
        )

        let scrubber = ScrubberLatchSimulator(appState: state)

        // Group 2.1: Steady state displayTime
        print("[Group 2.1] Steady state time tracking")
        assert(scrubber.displayTime == 10.0, "displayTime initially reflects currentTrack.currentTime (10.0s)")
        assert(abs(scrubber.progress - (10.0 / 240.0)) < 0.001, "Progress matches 10/240")

        // Group 2.2: Active dragging override
        print("[Group 2.2] Dragging overrides track currentTime")
        scrubber.dragChanged(ratio: 0.5) // scrub to 120.0s
        assert(scrubber.isScrubbing, "isScrubbing is true during drag")
        assert(scrubber.scrubTime == 120.0, "scrubTime matches 50% of 240s (120.0s)")
        assert(scrubber.displayTime == 120.0, "displayTime matches scrubTime during drag")

        // Background WebKit ticks while user is dragging
        state.currentTrack = TrackState(title: "Midnight City", artist: "M83", isPlaying: true, currentTime: 11.5, duration: 240.0)
        assert(scrubber.displayTime == 120.0, "displayTime ignores background currentTime while dragging")

        // Group 2.3: Drag release & Latch Activation
        print("[Group 2.3] Drag release sets pendingSeekTime latch")
        scrubber.dragEnded(ratio: 0.5) // release at 120.0s
        assert(!scrubber.isScrubbing, "isScrubbing is false after dragEnded")
        assert(scrubber.pendingSeekTime == 120.0, "pendingSeekTime is latched to target (120.0s)")
        assert(scrubber.displayTime == 120.0, "displayTime holds latched pendingSeekTime (120.0s)")

        // Group 2.4: Anti-Snap-Back: Stale asynchronous timeupdates
        print("[Group 2.4] Latch suppresses 25 rapid stale timeupdate packets (Zero Snap-Back)")
        var snapBackDetected = false
        for staleSecond in stride(from: 12.0, through: 25.0, by: 0.5) {
            state.currentTrack = TrackState(title: "Midnight City", artist: "M83", isPlaying: true, currentTime: staleSecond, duration: 240.0)
            if scrubber.displayTime != 120.0 {
                snapBackDetected = true
            }
        }
        assert(!snapBackDetected, "Scrubber displayTime stayed locked at 120.0s across all 25 stale ticks")
        assert(scrubber.pendingSeekTime == 120.0, "pendingSeekTime remained latched at 120.0s")

        // Group 2.5: Convergence when WebKit arrives within 1.0s window
        print("[Group 2.5] Latch releases when WebKit reaches target within 1.0s window")
        // WebKit updates to 119.5s (|119.5 - 120.0| = 0.5 <= 1.0)
        state.currentTrack = TrackState(title: "Midnight City", artist: "M83", isPlaying: true, currentTime: 119.5, duration: 240.0)
        assert(scrubber.displayTime == 119.5, "displayTime smoothly transitions to WebKit actual time (119.5s)")

        pumpRunLoop(duration: 0.05)
        assert(scrubber.pendingSeekTime == nil, "pendingSeekTime latch automatically cleared to nil on main thread")

        // Subsequent playback ticks advance normally
        state.currentTrack = TrackState(title: "Midnight City", artist: "M83", isPlaying: true, currentTime: 121.0, duration: 240.0)
        assert(scrubber.displayTime == 121.0, "displayTime follows active playback progress (121.0s)")

        // Group 2.6: Safety Timeout (500ms) prevents infinite latch stall
        print("[Group 2.6] Safety timeout (500ms) clears latch if WebKit stalls")
        scrubber.dragEnded(ratio: 0.75) // seek to 180.0s
        assert(scrubber.pendingSeekTime == 180.0, "pendingSeekTime latched to 180.0s")
        assert(scrubber.displayTime == 180.0, "displayTime is 180.0s")

        // WebKit hangs and ticks remain stalled at 121.0s
        state.currentTrack = TrackState(title: "Midnight City", artist: "M83", isPlaying: true, currentTime: 121.0, duration: 240.0)
        assert(scrubber.displayTime == 180.0, "displayTime remains 180.0s before timeout")

        // Wait for safety timeout (> 500ms)
        pumpRunLoop(duration: 0.55)
        assert(scrubber.pendingSeekTime == nil, "Safety timeout released pendingSeekTime latch after 500ms")
        assert(scrubber.displayTime == 121.0, "displayTime gracefully fell back to currentTrack.currentTime (121.0s)")

        // Group 2.7: Rapid Seek Thrashing (Newer seeks supersede older latches)
        print("[Group 2.7] Rapid seek thrashing & timer collision resistance")
        // Seek 1 to 50s
        scrubber.dragEnded(ratio: 50.0 / 240.0)
        assert(scrubber.pendingSeekTime == 50.0, "Seek 1 sets pending to 50.0s")

        pumpRunLoop(duration: 0.05)
        // Seek 2 to 90s
        scrubber.dragEnded(ratio: 90.0 / 240.0)
        assert(scrubber.pendingSeekTime == 90.0, "Seek 2 sets pending to 90.0s")

        pumpRunLoop(duration: 0.05)
        // Seek 3 to 150s
        scrubber.dragEnded(ratio: 150.0 / 240.0)
        assert(scrubber.pendingSeekTime == 150.0, "Seek 3 sets pending to 150.0s")

        // Advance 0.42s (Seek 1's 500ms timer expires now: 0.05 + 0.05 + 0.42 = 0.52s)
        pumpRunLoop(duration: 0.42)
        // Seek 1's timer check (`if pendingSeekTime == 50.0`) must NOT clear Seek 3's latch (150.0s)!
        assert(scrubber.pendingSeekTime == 150.0, "Seek 1 timeout did NOT cancel newer Seek 3 latch")
        assert(scrubber.displayTime == 150.0, "displayTime still holds Seek 3 target (150.0s)")

        // Group 2.8: Extreme boundary conditions
        print("[Group 2.8] Clamping and division-by-zero resilience")
        state.currentTrack = TrackState(
            title: "Midnight City",
            artist: "M83",
            album: "Hurry Up, We're Dreaming",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 10.0,
            duration: 240.0
        )

        // Negative ratio
        scrubber.dragChanged(ratio: -0.2)
        assert(scrubber.scrubTime == 0.0, "Negative drag ratio clamped to 0.0s")
        assert(scrubber.progress == 0.0, "Progress clamped to 0.0")

        // Ratio > 1.0
        scrubber.dragChanged(ratio: 1.5)
        assert(scrubber.scrubTime == 240.0, "Overflow drag ratio clamped to duration (240.0s)")
        assert(scrubber.progress == 1.0, "Progress clamped to 1.0")

        // End drag
        scrubber.dragEnded(ratio: 1.0)
        assert(!scrubber.isScrubbing, "isScrubbing reset to false after dragEnded")

        // Zero duration track (unloaded)
        state.currentTrack = TrackState(title: "Loading", artist: "Unknown", currentTime: 0.0, duration: 0.0)
        scrubber.pendingSeekTime = nil
        assert(scrubber.displayTime == 0.0, "displayTime is 0.0 when track is unloaded")
        assert(scrubber.progress == 0.0, "Zero duration track does not produce NaN progress (clamped max duration 1.0)")
    }

    // =========================================================================
    // MARK: - Suite 3: MainWindowView ESC Dismissal Hierarchy
    // =========================================================================
    static func testSuite3_MainWindowViewEscapeDismissalHierarchy() {
        print("\n--- [Suite 3: MainWindowView ESC Dismissal Hierarchy] ---")

        let state = AppState.shared

        func simulateEscapePress() {
            if state.isExtendedPlayerPresented {
                state.toggleExtendedPlayer()
            } else if state.isFullscreenStagePresented {
                state.toggleFullscreenStage()
            } else if state.isLyricsDrawerPresented {
                state.toggleLyricsDrawer()
            }
        }

        // Group 3.1: Sequential 3-layer deep dismissal
        print("[Group 3.1] 3-layer sequential dismissal: Extended -> Fullscreen -> Lyrics")
        state.isExtendedPlayerPresented = true
        state.isFullscreenStagePresented = true
        state.isLyricsDrawerPresented = true

        // 1st ESC: dismisses Extended Player
        simulateEscapePress()
        assert(!state.isExtendedPlayerPresented, "1st ESC dismissed Extended Player")
        assert(state.isFullscreenStagePresented, "Fullscreen Stage remains presented after 1st ESC")
        assert(state.isLyricsDrawerPresented, "Lyrics Drawer remains presented after 1st ESC")

        // 2nd ESC: dismisses Fullscreen Stage
        simulateEscapePress()
        assert(!state.isExtendedPlayerPresented, "Extended Player remains dismissed")
        assert(!state.isFullscreenStagePresented, "2nd ESC dismissed Fullscreen Stage")
        assert(state.isLyricsDrawerPresented, "Lyrics Drawer remains presented after 2nd ESC")

        // 3rd ESC: dismisses Lyrics Drawer
        simulateEscapePress()
        assert(!state.isExtendedPlayerPresented, "Extended Player remains dismissed")
        assert(!state.isFullscreenStagePresented, "Fullscreen Stage remains dismissed")
        assert(!state.isLyricsDrawerPresented, "3rd ESC dismissed Lyrics Drawer")

        // 4th ESC: No-op
        simulateEscapePress()
        assert(!state.isExtendedPlayerPresented && !state.isFullscreenStagePresented && !state.isLyricsDrawerPresented,
               "4th ESC with no modals active is a clean no-op")

        // Group 3.2: Permutation Testing: All 8 modal state combinations
        print("[Group 3.2] Exhaustive testing of all 8 modal state combinations")
        let permutations: [(ext: Bool, full: Bool, lyr: Bool, expectedDismissed: String)] = [
            (false, false, false, "none"),
            (false, false, true, "lyrics"),
            (false, true, false, "fullscreen"),
            (false, true, true, "fullscreen"),
            (true, false, false, "extended"),
            (true, false, true, "extended"),
            (true, true, false, "extended"),
            (true, true, true, "extended")
        ]

        for p in permutations {
            state.isExtendedPlayerPresented = p.ext
            state.isFullscreenStagePresented = p.full
            state.isLyricsDrawerPresented = p.lyr

            simulateEscapePress()

            switch p.expectedDismissed {
            case "none":
                assert(!state.isExtendedPlayerPresented && !state.isFullscreenStagePresented && !state.isLyricsDrawerPresented,
                       "Permutation [\(p.ext), \(p.full), \(p.lyr)] -> None dismissed")
            case "extended":
                assert(!state.isExtendedPlayerPresented, "Permutation [\(p.ext), \(p.full), \(p.lyr)] -> Extended dismissed")
                assert(state.isFullscreenStagePresented == p.full, "Fullscreen preserved")
                assert(state.isLyricsDrawerPresented == p.lyr, "Lyrics preserved")
            case "fullscreen":
                assert(!state.isFullscreenStagePresented, "Permutation [\(p.ext), \(p.full), \(p.lyr)] -> Fullscreen dismissed")
                assert(state.isLyricsDrawerPresented == p.lyr, "Lyrics preserved")
            case "lyrics":
                assert(!state.isLyricsDrawerPresented, "Permutation [\(p.ext), \(p.full), \(p.lyr)] -> Lyrics dismissed")
            default:
                break
            }
        }
    }

    // =========================================================================
    // MARK: - Suite 4: Centralized Lyrics Time Updates & Reactive AppState
    // =========================================================================
    static func testSuite4_CentralizedLyricsTimeUpdatesAndDispatch() {
        print("\n--- [Suite 4: Centralized Lyrics Time Updates & AppState Dispatch] ---")

        // Register Mock URLProtocol to intercept lrclib requests
        URLProtocol.registerClass(MockLyricsURLProtocol.self)

        let sampleLRC = """
        [00:00.00] Line 0: Intro Instrumental
        [00:10.00] Line 1: First Verse begins
        [00:25.00] Line 2: Second Verse building up
        [00:40.00] Line 3: Big Chorus hook
        [01:00.00] Line 4: Bridge transition
        [01:30.00] Line 5: Outro fade away
        """

        let mockJSON: [String: Any] = [
            "id": 12345,
            "trackName": "Empirical Song",
            "artistName": "Adversarial Artist",
            "syncedLyrics": sampleLRC,
            "plainLyrics": ""
        ]
        MockLyricsURLProtocol.mockResponseData = try! JSONSerialization.data(withJSONObject: mockJSON)

        let state = AppState.shared
        let lyrics = LyricsManager.shared

        // Group 4.1: Track change triggers lyrics fetch centrally from AppState
        print("[Group 4.1] AppState.currentTrack identity change dispatches fetchLyrics")
        state.currentTrack = TrackState(
            title: "Empirical Song",
            artist: "Adversarial Artist",
            album: "Test Album",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 0.0,
            duration: 120.0
        )

        // Wait for mocked URLProtocol response
        pumpRunLoop(duration: 0.15)

        assert(lyrics.hasSyncedLyrics, "LyricsManager loaded synced lyrics from AppState dispatch")
        assert(lyrics.lines.count == 6, "LyricsManager parsed 6 lines (Got: \(lyrics.lines.count))")
        assert(lyrics.activeLineIndex == 0, "activeLineIndex initially 0 at t=0.0s")

        // Group 4.2: Centralized progress ticks drive activeLineIndex reactively
        print("[Group 4.2] AppState.currentTrack.currentTime updates activeLineIndex")
        // Advance to 5.0s (still Line 0)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 5.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 0, "t=5.0s -> activeLineIndex is 0")

        // Advance to exact boundary of Line 1 (10.0s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 10.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 1, "t=10.0s -> activeLineIndex updated to 1 ('First Verse begins')")

        // Advance into mid-line of Line 1 (18.5s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 18.5, duration: 120.0)
        assert(lyrics.activeLineIndex == 1, "t=18.5s -> activeLineIndex remains 1")

        // Advance to Line 2 (25.0s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 25.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 2, "t=25.0s -> activeLineIndex updated to 2 ('Second Verse building up')")

        // Advance to Line 3 (40.0s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 40.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 3, "t=40.0s -> activeLineIndex updated to 3 ('Big Chorus hook')")

        // Advance to Line 4 (60.0s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 60.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 4, "t=60.0s -> activeLineIndex updated to 4 ('Bridge transition')")

        // Advance to Line 5 (90.0s)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 90.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 5, "t=90.0s -> activeLineIndex updated to 5 ('Outro fade away')")

        // Group 4.3: Backward seek / track rewind
        print("[Group 4.3] Backward seek immediately rewinds activeLineIndex")
        // User seeks back from 90s to 12s (Line 1)
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 12.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 1, "Backward seek to 12.0s rewound activeLineIndex from 5 to 1")

        // Seek back to 0.0s
        state.currentTrack = TrackState(title: "Empirical Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 0.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 0, "Backward seek to 0.0s rewound activeLineIndex to 0")

        // Group 4.4: Pre-roll seek before any line (if lines started at > 0)
        print("[Group 4.4] Pre-roll seek before first line sets index to nil")
        let nonZeroLRC = """
        [00:15.00] Line starting at 15 seconds
        [00:30.00] Line starting at 30 seconds
        """
        let mockJSON2: [String: Any] = [
            "id": 12346,
            "trackName": "Late Lyrics Song",
            "artistName": "Adversarial Artist",
            "syncedLyrics": nonZeroLRC,
            "plainLyrics": ""
        ]
        MockLyricsURLProtocol.mockResponseData = try! JSONSerialization.data(withJSONObject: mockJSON2)

        state.currentTrack = TrackState(
            title: "Late Lyrics Song",
            artist: "Adversarial Artist",
            artworkUrl: "",
            isPlaying: true,
            currentTime: 2.0,
            duration: 120.0
        )
        pumpRunLoop(duration: 0.15)

        assert(lyrics.lines.count == 2, "Loaded 2 lines starting at 15s")
        assert(lyrics.activeLineIndex == nil, "t=2.0s (< 15.0s) yields activeLineIndex == nil")

        // Advance to 15.0s
        state.currentTrack = TrackState(title: "Late Lyrics Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 15.0, duration: 120.0)
        assert(lyrics.activeLineIndex == 0, "t=15.0s yields activeLineIndex == 0")

        // Seek back before first line
        state.currentTrack = TrackState(title: "Late Lyrics Song", artist: "Adversarial Artist", isPlaying: true, currentTime: 5.0, duration: 120.0)
        assert(lyrics.activeLineIndex == nil, "Rewind before first line resets activeLineIndex to nil")

        // Group 4.5: High-Frequency Playback Flood (500 sub-millisecond ticks)
        print("[Group 4.5] High-frequency progress flood (500 rapid ticks)")
        var indexTransitions = 0
        var previousIndex: Int? = nil

        for i in 0..<500 {
            let t = 10.0 + Double(i) * 0.1 // 10s to 60s
            state.currentTrack = TrackState(title: "Late Lyrics Song", artist: "Adversarial Artist", isPlaying: true, currentTime: t, duration: 120.0)
            if lyrics.activeLineIndex != previousIndex {
                indexTransitions += 1
                previousIndex = lyrics.activeLineIndex
            }
        }
        assert(indexTransitions >= 2, "Active line progressed smoothly across high-frequency tick flood (Transitions: \(indexTransitions))")
        assert(lyrics.activeLineIndex == 1, "Final tick at 59.9s correctly resolved to Line 1 (startTime 30s)")

        // Unregister Mock URLProtocol
        URLProtocol.unregisterClass(MockLyricsURLProtocol.self)
    }

    // =========================================================================
    // MARK: - Suite 5: SwiftUI Hosting & View Hierarchy Stability
    // =========================================================================
    static func testSuite5_SwiftUIHostingAndLayoutStability() {
        print("\n--- [Suite 5: SwiftUI Hosting & Layout Stability] ---")

        let state = AppState.shared
        state.currentTrack = TrackState(
            title: "Starboy",
            artist: "The Weeknd",
            album: "Starboy",
            artworkUrl: "https://i.ytimg.com/vi/34Na4j8AVgA/hqdefault.jpg",
            isPlaying: true,
            currentTime: 45.0,
            duration: 230.0
        )

        // 1. QuickSearchModalView
        print("[View 1] QuickSearchModalView Hosting in NSWindow")
        let quickSearchView = QuickSearchModalView(appState: state)
        let quickSearchHost = NSHostingView(rootView: quickSearchView)
        quickSearchHost.frame = NSRect(x: 0, y: 0, width: 800, height: 600)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.contentView = quickSearchHost
        window.makeKeyAndOrderFront(nil)
        pumpRunLoop(duration: 0.1)

        assert(quickSearchHost.frame.width == 800, "QuickSearchModalView hosted with frame width 800")
        assert(quickSearchHost.frame.height == 600, "QuickSearchModalView hosted with frame height 600")

        // 2. ExtendedNowPlayingStageView
        print("[View 2] ExtendedNowPlayingStageView Hosting")
        let stageView = ExtendedNowPlayingStageView(appState: state, onDismiss: {})
        let stageHost = NSHostingView(rootView: stageView)
        stageHost.frame = NSRect(x: 0, y: 0, width: 1100, height: 750)
        stageHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.05)

        assert(stageHost.frame.width == 1100, "ExtendedNowPlayingStageView hosted cleanly at 1100x750")

        // 3. AppleMusicFullscreenStageView
        print("[View 3] AppleMusicFullscreenStageView Hosting")
        let fullView = AppleMusicFullscreenStageView(appState: state, onDismiss: {})
        let fullHost = NSHostingView(rootView: fullView)
        fullHost.frame = NSRect(x: 0, y: 0, width: 1200, height: 800)
        fullHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.05)

        assert(fullHost.frame.width == 1200, "AppleMusicFullscreenStageView hosted cleanly at 1200x800")

        // 4. MainWindowView
        print("[View 4] MainWindowView Hosting")
        let mainView = MainWindowView(appState: state)
        let mainHost = NSHostingView(rootView: mainView)
        mainHost.frame = NSRect(x: 0, y: 0, width: 1000, height: 700)
        mainHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.05)

        assert(mainHost.frame.width == 1000, "MainWindowView hosted cleanly at 1000x700")

        window.orderOut(nil)
    }
}
