import Foundation
import AppKit
import SwiftUI
import Combine
import YouTubeMusicNative

@main
final class Milestone1DynamicIslandAdversarialTests {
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

    static func makeDummyMouseEvent(type: NSEvent.EventType = .mouseEntered) -> NSEvent {
        NSEvent.enterExitEvent(
            with: type,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            eventNumber: 0,
            trackingNumber: 0,
            userData: nil
        ) ?? NSEvent()
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        print("=================================================================")
        print("RUNNING MILESTONE 1 ADVERSARIAL & STRESS HARNESS: DYNAMIC ISLAND")
        print("=================================================================")

        testLifecycleAndBasicControls()
        testAutoShowLoopPreventionUnderPlaybackTicks()
        testTrackTransitionAutoShowAndReset()
        testHoverHysteresisAndExitGraceTimer()
        testClickToPinLockingAndImmunity()
        testObservableObjectEmissions()
        testFullscreenAndStageSuppression()
        testNotchGeometryCalculationsAndClearance()

        print("\n=================================================================")
        print("MILESTONE 1 ADVERSARIAL SUITE COMPLETE:")
        print("  Passed: \(passedAssertions)/\(totalAssertions) (\(totalAssertions > 0 ? (passedAssertions * 100) / totalAssertions : 0)%)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("\nFAILURES DETECTED:")
            for msg in failureMessages {
                print("  - \(msg)")
            }
            exit(1)
        }
    }

    // MARK: - 1. Lifecycle and Basic Controls
    static func testLifecycleAndBasicControls() {
        print("\n[Group 1] Controller Lifecycle, Panel Allocation & Basic Toggle")

        let controller = DynamicIslandWindowController.shared

        // Reset to known state
        controller.hide()
        pumpRunLoop(duration: 0.05)

        assert(!controller.isVisible, "Initially isVisible == false after hide()")
        assert(controller.mode == .compact, "Initially mode == .compact")
        assert(!controller.isPinned, "Initially isPinned == false")
        assert(!controller.isExpanded, "Initially isExpanded helper == false")

        // Show controller
        controller.show()
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller isVisible == true after show()")

        // Toggle to hide
        controller.toggle()
        pumpRunLoop(duration: 0.05)
        assert(!controller.isVisible, "Controller isVisible == false after toggle() from visible")

        // Toggle to show
        controller.toggle()
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller isVisible == true after toggle() from hidden")

        // Explicit setMode transitions
        controller.setMode(.medium, animate: false)
        assert(controller.mode == .medium, "mode == .medium after setMode(.medium)")
        assert(!controller.isExpanded, "isExpanded == false in medium mode")

        controller.setMode(.expanded, animate: false)
        assert(controller.mode == .expanded, "mode == .expanded after setMode(.expanded)")
        assert(controller.isExpanded, "isExpanded == true in expanded mode")

        controller.setMode(.compact, animate: false)
        assert(controller.mode == .compact, "mode == .compact after setMode(.compact)")
    }

    // MARK: - 2. Auto-Show Loop Prevention Under Playback Ticks
    static func testAutoShowLoopPreventionUnderPlaybackTicks() {
        print("\n[Group 2] Auto-Show Loop Suppression Under Playback Progress Ticks")

        let controller = DynamicIslandWindowController.shared
        let appState = AppState.shared

        // Set initial playing track
        appState.currentTrack = TrackState(
            title: "Adversarial Stress Track",
            artist: "Loop Test Artist",
            album: "Test Album",
            isPlaying: true,
            currentTime: 0,
            duration: 300
        )
        pumpRunLoop(duration: 0.05)

        // User explicitly dismisses island
        controller.hide()
        pumpRunLoop(duration: 0.05)
        assert(!controller.isVisible, "Dynamic Island dismissed by user via hide()")

        // Adversarial condition: simulate 10 consecutive 1-second progress ticks
        // Earlier versions re-opened the island on every single tick.
        var tickTriggeredShow = false
        for second in 1...10 {
            appState.currentTrack = TrackState(
                title: "Adversarial Stress Track",
                artist: "Loop Test Artist",
                album: "Test Album",
                isPlaying: true,
                currentTime: Double(second),
                duration: 300
            )
            pumpRunLoop(duration: 0.02)
            if controller.isVisible {
                tickTriggeredShow = true
                break
            }
        }

        assert(!tickTriggeredShow, "10 consecutive currentTime ticks did NOT re-trigger show() [Loop Prevented]")
        assert(!controller.isVisible, "Controller remains hidden across all 10 progress ticks")

        // Stress: Burst 50 rapid sub-millisecond progress updates
        var burstTriggeredShow = false
        for burst in 11...60 {
            appState.currentTrack = TrackState(
                title: "Adversarial Stress Track",
                artist: "Loop Test Artist",
                album: "Test Album",
                isPlaying: true,
                currentTime: Double(burst) * 0.1,
                duration: 300
            )
            pumpRunLoop(duration: 0.002)
            if controller.isVisible {
                burstTriggeredShow = true
                break
            }
        }

        assert(!burstTriggeredShow, "Burst of 50 rapid sub-millisecond progress ticks did NOT trigger show()")
        assert(!controller.isVisible, "Controller remains hidden during rapid progress update flood")
    }

    // MARK: - 3. Track Transition Auto-Show & User Dismissal Reset
    static func testTrackTransitionAutoShowAndReset() {
        print("\n[Group 3] Track Transition Auto-Show & User Dismissal Reset")

        let controller = DynamicIslandWindowController.shared
        let appState = AppState.shared

        // Island is currently hidden from Group 2 with userDismissed = true
        assert(!controller.isVisible, "Precondition: controller is hidden with userDismissed flag active")

        // Edge case: Track update with empty title should NOT trigger auto-show or reset dismissal
        appState.currentTrack = TrackState(
            title: "",
            artist: "Unknown",
            album: "",
            isPlaying: true,
            currentTime: 0,
            duration: 0
        )
        pumpRunLoop(duration: 0.05)
        assert(!controller.isVisible, "Empty track title did NOT trigger auto-show")

        // Edge case: Track update while paused (isPlaying = false) should NOT trigger auto-show
        appState.currentTrack = TrackState(
            title: "Paused New Song",
            artist: "Paused Artist",
            album: "Album",
            isPlaying: false,
            currentTime: 0,
            duration: 240
        )
        pumpRunLoop(duration: 0.05)
        assert(!controller.isVisible, "New track while paused (isPlaying == false) did NOT trigger auto-show")

        // Valid track change with active playback: Should reset userDismissed and auto-show!
        appState.currentTrack = TrackState(
            title: "Brand New Track Alpha",
            artist: "Artist Alpha",
            album: "Album Alpha",
            isPlaying: true,
            currentTime: 0,
            duration: 210
        )
        pumpRunLoop(duration: 0.08)
        assert(controller.isVisible, "New track change (Alpha) automatically triggered show() and reset dismissal")

        // Dismiss again
        controller.hide()
        pumpRunLoop(duration: 0.05)
        assert(!controller.isVisible, "Controller hidden again by user")

        // Transition from Track Alpha to Track Beta: Should auto-show again!
        appState.currentTrack = TrackState(
            title: "Brand New Track Beta",
            artist: "Artist Beta",
            album: "Album Beta",
            isPlaying: true,
            currentTime: 0,
            duration: 180
        )
        pumpRunLoop(duration: 0.08)
        assert(controller.isVisible, "Transition to Track Beta automatically triggered show()")

        // Dismiss again
        controller.hide()
        pumpRunLoop(duration: 0.05)

        // Cycle back to Track Alpha: Should recognize title divergence from Beta and auto-show!
        appState.currentTrack = TrackState(
            title: "Brand New Track Alpha",
            artist: "Artist Alpha",
            album: "Album Alpha",
            isPlaying: true,
            currentTime: 0,
            duration: 210
        )
        pumpRunLoop(duration: 0.08)
        assert(controller.isVisible, "Cycling back from Beta to Alpha triggered auto-show")
    }

    // MARK: - 4. Hover Hysteresis & 350ms Exit Grace Timer
    static func testHoverHysteresisAndExitGraceTimer() {
        print("\n[Group 4] Hover Hysteresis & 350ms Exit Grace Timer")

        let controller = DynamicIslandWindowController.shared
        controller.show()
        controller.setMode(.compact, animate: false)
        controller.setPinned(false)
        pumpRunLoop(duration: 0.05)

        assert(controller.mode == .compact, "Precondition: Mode is .compact")
        assert(!controller.isPinned, "Precondition: isPinned is false")

        let enterEvent = makeDummyMouseEvent(type: .mouseEntered)
        let exitEvent = makeDummyMouseEvent(type: .mouseExited)

        // 1. Mouse enters: expands to .medium
        controller.mouseEntered(with: enterEvent)
        assert(controller.mode == .medium, "mouseEntered expands mode to .medium")

        // 2. Mouse exits: immediate check MUST still be .medium (350ms grace timer initiated)
        controller.mouseExited(with: exitEvent)
        assert(controller.mode == .medium, "Immediately after mouseExited, mode is STILL .medium (no instant collapse)")

        // 3. Mid-grace re-entry cancellation:
        // Wait 150ms (< 350ms grace period), then re-enter
        pumpRunLoop(duration: 0.15)
        assert(controller.mode == .medium, "After 150ms (< 350ms), mode is STILL .medium")
        controller.mouseEntered(with: enterEvent) // Cancels exitGraceTimer

        // Wait another 400ms (> 350ms from exit) to verify timer was indeed cancelled
        pumpRunLoop(duration: 0.40)
        assert(controller.mode == .medium, "Timer was cancelled: mode remains .medium after re-entry")

        // 4. Grace timer expiration:
        // Now exit and allow full 420ms (> 350ms) to elapse
        controller.mouseExited(with: exitEvent)
        assert(controller.mode == .medium, "Immediate mode check is still .medium")
        pumpRunLoop(duration: 0.42)
        assert(controller.mode == .compact, "After 420ms (> 350ms grace period), mode collapsed to .compact")

        // 5. Stress test: Rapid 50 alternating enter/exit calls in tight loop
        for _ in 1...50 {
            controller.mouseEntered(with: enterEvent)
            controller.mouseExited(with: exitEvent)
        }
        // Immediately after flurry of calls, should still be in grace period
        assert(controller.mode == .medium, "After 50 rapid enter/exit calls, mode remains .medium during grace period")
        // After full grace period, settles back to .compact
        pumpRunLoop(duration: 0.42)
        assert(controller.mode == .compact, "Rapid hover thrashing settled cleanly to .compact after timer expiration")
    }

    // MARK: - 5. Click-to-Pin Locking & Immunity to Exit Grace
    static func testClickToPinLockingAndImmunity() {
        print("\n[Group 5] Click-to-Pin Mode Locking & Exit Grace Immunity")

        let controller = DynamicIslandWindowController.shared
        controller.show()
        controller.setMode(.compact, animate: false)
        controller.setPinned(false)
        pumpRunLoop(duration: 0.05)

        let exitEvent = makeDummyMouseEvent(type: .mouseExited)
        let enterEvent = makeDummyMouseEvent(type: .mouseEntered)

        // Pin from compact mode: togglePin() expands to .expanded and sets isPinned = true
        controller.togglePin()
        assert(controller.isPinned, "togglePin() set isPinned == true")
        assert(controller.mode == .expanded, "togglePin() from compact locked mode into .expanded")
        assert(controller.isExpanded, "isExpanded == true")

        // While pinned, mouseExited should NOT collapse the island
        controller.mouseExited(with: exitEvent)
        assert(controller.mode == .expanded, "mouseExited while pinned does not collapse immediately")
        pumpRunLoop(duration: 0.42)
        assert(controller.mode == .expanded, "After 420ms, mode remains locked in .expanded while pinned")
        assert(controller.isPinned, "isPinned remains true")

        // While pinned, mouseEntered does not alter expanded mode
        controller.mouseEntered(with: enterEvent)
        assert(controller.mode == .expanded, "mouseEntered while pinned retains .expanded mode")

        // Unpin via togglePin()
        controller.togglePin()
        assert(!controller.isPinned, "Second togglePin() set isPinned == false")
        assert(controller.mode == .expanded, "Mode remains .expanded until unhover/collapse")

        // Now mouseExited should trigger 350ms collapse
        controller.mouseExited(with: exitEvent)
        assert(controller.mode == .expanded, "Immediately after unpinned exit, mode is still .expanded")
        pumpRunLoop(duration: 0.42)
        assert(controller.mode == .compact, "After grace period, unpinned island collapsed to .compact")

        // Explicit setPinned tests
        controller.setPinned(true)
        assert(controller.isPinned, "setPinned(true) sets isPinned == true")
        controller.setPinned(false)
        assert(!controller.isPinned, "setPinned(false) sets isPinned == false")
    }

    // MARK: - 6. ObservableObject Emissions
    static func testObservableObjectEmissions() {
        print("\n[Group 6] ObservableObject & @Published Reactive Emissions")

        let controller = DynamicIslandWindowController.shared
        var cancellables = Set<AnyCancellable>()

        var isVisibleEmissions: [Bool] = []
        var modeEmissions: [IslandMode] = []
        var isPinnedEmissions: [Bool] = []
        var objectWillChangeCount = 0

        controller.$isVisible
            .sink { isVisibleEmissions.append($0) }
            .store(in: &cancellables)

        controller.$mode
            .sink { modeEmissions.append($0) }
            .store(in: &cancellables)

        controller.$isPinned
            .sink { isPinnedEmissions.append($0) }
            .store(in: &cancellables)

        controller.objectWillChange
            .sink { objectWillChangeCount += 1 }
            .store(in: &cancellables)

        // Perform mutations and verify emission streams
        controller.show()
        pumpRunLoop(duration: 0.05)

        controller.setMode(.medium, animate: false)
        pumpRunLoop(duration: 0.05)

        controller.setMode(.expanded, animate: false)
        pumpRunLoop(duration: 0.05)

        controller.setPinned(true)
        pumpRunLoop(duration: 0.05)

        controller.setPinned(false)
        pumpRunLoop(duration: 0.05)

        controller.hide()
        pumpRunLoop(duration: 0.05)

        assert(isVisibleEmissions.count >= 2, "$isVisible emitted multiple values (Count: \(isVisibleEmissions.count))")
        assert(isVisibleEmissions.contains(true) && isVisibleEmissions.contains(false), "$isVisible emitted both true and false")

        assert(modeEmissions.contains(.medium), "$mode emitted .medium")
        assert(modeEmissions.contains(.expanded), "$mode emitted .expanded")
        assert(modeEmissions.contains(.compact), "$mode emitted .compact")

        assert(isPinnedEmissions.contains(true), "$isPinned emitted true")
        assert(isPinnedEmissions.contains(false), "$isPinned emitted false")

        assert(objectWillChangeCount >= 4, "objectWillChange fired on state transitions (Count: \(objectWillChangeCount))")
    }

    // MARK: - 7. Fullscreen & Stage Presentation Suppression
    static func testFullscreenAndStageSuppression() {
        print("\n[Group 7] Space & Stage Presentation Suppression")

        let controller = DynamicIslandWindowController.shared
        let appState = AppState.shared

        controller.show()
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Precondition: Controller is visible")

        // 1. Fullscreen stage presentation suppression
        appState.isFullscreenStagePresented = true
        pumpRunLoop(duration: 0.05)
        // Window orders out; isVisible remains true as desired user intent
        assert(controller.isVisible, "Controller isVisible remains true during fullscreen stage")

        appState.isFullscreenStagePresented = false
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller restores when fullscreen stage dismissed")

        // 2. Extended player stage presentation suppression
        appState.isExtendedPlayerPresented = true
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller retains isVisible during extended player presentation")

        appState.isExtendedPlayerPresented = false
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller restores when extended player dismissed")

        // 3. Fullscreen notification suppression
        NotificationCenter.default.post(name: NSWindow.willEnterFullScreenNotification, object: nil)
        pumpRunLoop(duration: 0.05)

        NotificationCenter.default.post(name: NSWindow.didExitFullScreenNotification, object: nil)
        pumpRunLoop(duration: 0.05)
        assert(controller.isVisible, "Controller re-shows after exiting fullscreen space")
    }

    // MARK: - 8. NotchGeometry Calculations & Occlusion Clearance
    static func testNotchGeometryCalculationsAndClearance() {
        print("\n[Group 8] NotchGeometry Sizing, Anchoring & Hardware Clearance")

        let fallbackGeom = NotchGeometry(screen: nil)
        assert(!fallbackGeom.hasPhysicalNotch, "Headless fallback hasPhysicalNotch == false")
        assert(fallbackGeom.compactPillWidth == 210.0, "Non-notch compact pill width is 210.0pt")
        assert(fallbackGeom.compactPillHeight == 32.0, "Non-notch compact pill height is 32.0pt")
        assert(fallbackGeom.mediumWidth == 320.0, "Medium width is 320.0pt")
        assert(fallbackGeom.mediumHeight == 58.0, "Medium height is 58.0pt")
        assert(fallbackGeom.expandedWidth == 380.0, "Expanded width is 380.0pt")
        assert(fallbackGeom.expandedHeight == 150.0, "Expanded height is 150.0pt")

        // Effective dimensions matching mode
        assert(fallbackGeom.width(for: .compact) == 210.0, "width(for: .compact) == 210.0 on non-notch")
        assert(fallbackGeom.height(for: .compact) == 32.0, "height(for: .compact) == 32.0 on non-notch")
        assert(fallbackGeom.width(for: .medium) == 320.0, "width(for: .medium) == 320.0")
        assert(fallbackGeom.height(for: .medium) == 58.0, "height(for: .medium) == 58.0")
        assert(fallbackGeom.width(for: .expanded) == 380.0, "width(for: .expanded) == 380.0")
        assert(fallbackGeom.height(for: .expanded) == 150.0, "height(for: .expanded) == 150.0")

        // Target frame calculations on main screen (or fallback screen)
        if let screen = NSScreen.main {
            let controller = DynamicIslandWindowController.shared

            let compactFrame = controller.targetFrame(for: .compact, on: screen)
            let mediumFrame = controller.targetFrame(for: .medium, on: screen)
            let expandedFrame = controller.targetFrame(for: .expanded, on: screen)

            assert(compactFrame.width > 0 && compactFrame.height > 0, "Compact frame has positive dimensions: \(compactFrame.size)")
            assert(mediumFrame.width == 320.0 && mediumFrame.height == 58.0, "Medium frame matches 320x58: \(mediumFrame.size)")
            assert(expandedFrame.width == 380.0 && expandedFrame.height == 150.0, "Expanded frame matches 380x150: \(expandedFrame.size)")

            // Occlusion verification:
            // If screen has physical notch, expanded frame top MUST be <= (screen.frame.maxY - notchHeight - 6.0)
            if controller.notchGeometry.hasPhysicalNotch {
                let clearance = (screen.frame.maxY - controller.notchGeometry.notchHeight) - expandedFrame.maxY
                assert(clearance >= 5.9, "Expanded card top has >= 6pt clearance below camera notch (Clearance: \(clearance)pt)")
            } else {
                // On non-notch screen, expanded card is anchored below visibleFrame (menu bar)
                assert(expandedFrame.maxY <= screen.visibleFrame.maxY, "Expanded card is positioned below menu bar: maxY=\(expandedFrame.maxY) <= visibleFrame.maxY=\(screen.visibleFrame.maxY)")
            }
        }
    }
}
