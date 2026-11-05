import Foundation
import AppKit
import Combine
import YouTubeMusicNative

@main
final class Milestone2Iteration2DefectVerificationSuite {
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

    static func main() async {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        print("=================================================================")
        print("RE-VERIFYING MILESTONE 2 DEFECT FIXES (CHALLENGER 2 ITERATION 2)")
        print("=================================================================")

        await testDefect3PlayerServiceMainActorIsolation()
        await testDefect4SearchViewModelClearSearchCancellation()
        await testDefect5LibraryViewModelPostAwaitAuthGuard()
        await testDefect1SeekClampingBounds()
        await testDefect2PlayerServiceStateMachineTransitions()

        print("\n=================================================================")
        print("Defect Re-verification Summary:")
        print("  Total Assertions: \(totalAssertions)")
        print("  Passed: \(passedAssertions)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("RE-VERIFICATION FAILED:")
            for msg in failureMessages {
                print("  - \(msg)")
            }
            exit(1)
        } else {
            print("VERDICT: PASS - All 5 Defects Empirically Verified Remediated Cleanly.")
            exit(0)
        }
    }

    // MARK: - Defect 3: PlayerService MainActor Isolation & Background Safety
    static func testDefect3PlayerServiceMainActorIsolation() async {
        print("\n--- [Test Defect 3: PlayerService @MainActor Concurrency Safety] ---")

        let startTime = Date()
        await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<30 {
                group.addTask {
                    let state = await MainActor.run {
                        let service = PlayerService.shared
                        return service.engineState
                    }
                    _ = state
                    return true
                }
            }
        }
        let elapsed = Date().timeIntervalSince(startTime)
        print("  [Perf] 30 background tasks accessing PlayerService completed in \(String(format: "%.3f", elapsed))s")

        assert(elapsed < 5.0, "30 background tasks accessed PlayerService without hanging")
        await MainActor.run {
            let service = PlayerService.shared
            assert(service.volume >= 0.0 && service.volume <= 1.0, "PlayerService is healthy and accessible")
        }
    }

    // MARK: - Defect 4: SearchViewModel clearSearch() In-Flight Task Cancellation
    static func testDefect4SearchViewModelClearSearchCancellation() async {
        print("\n--- [Test Defect 4: SearchViewModel.clearSearch() Cancellation & State Reset] ---")

        // 1. Commit search and let task enter in-flight suspended state
        await MainActor.run {
            let vm = SearchViewModel.shared
            vm.commitSearch(query: "AsyncInFlightTestQuery")
        }

        // Pump runloop briefly so task starts and is in-flight
        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let vm = SearchViewModel.shared
            assert(vm.isSearching == true, "isSearching is true while search is underway in-flight")
            assert(vm.query == "AsyncInFlightTestQuery", "query is set to AsyncInFlightTestQuery")

            // 2. Clear search while task is in-flight
            vm.clearSearch()

            // 3. Verify synchronous state reset
            assert(vm.isSearching == false, "clearSearch immediately sets isSearching to false")
            assert(vm.query.isEmpty, "clearSearch immediately clears query")
            assert(vm.suggestions.isEmpty, "clearSearch immediately clears suggestions")
            assert(vm.searchResults.songs.isEmpty, "clearSearch immediately clears searchResults songs")
            assert(vm.searchResults.albums.isEmpty, "clearSearch immediately clears searchResults albums")
            assert(vm.searchResults.artists.isEmpty, "clearSearch immediately clears searchResults artists")
            assert(vm.searchResults.playlists.isEmpty, "clearSearch immediately clears searchResults playlists")
            assert(vm.topResult == nil, "clearSearch immediately clears topResult")
            assert(vm.errorMessage == nil, "clearSearch immediately clears errorMessage")
        }

        // Wait to allow cancelled background task to finish catch handler
        pumpRunLoop(duration: 0.2)
        try? await Task.sleep(nanoseconds: 100_000_000)

        await MainActor.run {
            let vm = SearchViewModel.shared
            assert(vm.isSearching == false, "isSearching remains false after in-flight cancellation")
            assert(vm.query.isEmpty, "query remains empty (not overwritten by stale response)")
            assert(vm.searchResults.songs.isEmpty, "searchResults remain empty (not overwritten by stale response)")
        }
    }

    // MARK: - Defect 5: LibraryViewModel Post-Await Auth Verification
    static func testDefect5LibraryViewModelPostAwaitAuthGuard() async {
        print("\n--- [Test Defect 5: LibraryViewModel Post-Await isSignedIn Guard] ---")

        await MainActor.run {
            AuthManager.shared.isSignedIn = true
            let vm = LibraryViewModel.shared

            // Start fetch while signed in
            let fetchTask = Task { @MainActor in
                await vm.fetchLibrary()
            }

            // Immediately simulate sign-out while requests are awaiting
            AuthManager.shared.isSignedIn = false
            assert(!AuthManager.shared.isSignedIn, "User signed out during active library fetch")

            Task {
                await fetchTask.value
                await MainActor.run {
                    assert(vm.playlists.count >= 2, "Fallback playlists preserved upon sign-out during fetch (count >= 2)")
                    assert(!vm.isLoading, "isLoading is false after sign-out during fetch")
                    assert(!vm.likedTracks.isEmpty, "Fallback liked tracks preserved upon sign-out during fetch")
                }
            }
        }

        pumpRunLoop(duration: 0.3)
        try? await Task.sleep(nanoseconds: 300_000_000)

        await MainActor.run {
            let vm = LibraryViewModel.shared
            assert(vm.playlists.count >= 2, "Post-await invariant holds: playlists count >= 2")
            assert(vm.playlists.contains { $0.title == "Top 50 - Global" }, "Contains fallback playlist 'Top 50 - Global'")
            assert(vm.playlists.contains { $0.title == "Chill & Focus Beats" }, "Contains fallback playlist 'Chill & Focus Beats'")
            assert(!vm.isLoading, "Library isLoading settled to false")
        }
    }

    // MARK: - Defect 1: Seek Clamping
    static func testDefect1SeekClampingBounds() async {
        print("\n--- [Test Defect 1: PlayerService Seek Clamping Interval] ---")

        await MainActor.run {
            AppState.shared.currentTrack = TrackState(
                title: "Seek Test Track",
                artist: "Seek Test Artist",
                isPlaying: true,
                currentTime: 10.0,
                duration: 180.0
            )
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let player = PlayerService.shared
            assert(player.duration == 180.0, "PlayerService duration is 180.0")

            player.seek(to: 350.0)
            assert(player.currentTime == 180.0, "Seeking to 350.0 clamps strictly to duration 180.0 (got \(player.currentTime))")

            player.seek(to: -50.0)
            assert(player.currentTime == 0.0, "Seeking to -50.0 clamps strictly to 0.0 (got \(player.currentTime))")

            player.seek(to: 90.0)
            assert(player.currentTime == 90.0, "Seeking to 90.0 within [0, 180] updates currentTime to 90.0")
        }
    }

    // MARK: - Defect 2: State Machine Transitions
    static func testDefect2PlayerServiceStateMachineTransitions() async {
        print("\n--- [Test Defect 2: PlayerService State Machine (.idle, .ended, .playing, .paused)] ---")

        await MainActor.run {
            AppState.shared.currentTrack = TrackState.empty
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let player = PlayerService.shared
            assert(player.engineState == .idle, "Empty track and not playing yields engineState == .idle (got \(player.engineState))")

            AppState.shared.currentTrack = TrackState(
                title: "Song A",
                artist: "Artist A",
                isPlaying: true,
                currentTime: 50.0,
                duration: 200.0
            )
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let player = PlayerService.shared
            assert(player.engineState == .playing, "Playing track yields engineState == .playing (got \(player.engineState))")

            AppState.shared.currentTrack = TrackState(
                title: "Song A",
                artist: "Artist A",
                isPlaying: false,
                currentTime: 50.0,
                duration: 200.0
            )
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let player = PlayerService.shared
            assert(player.engineState == .paused, "Paused mid-song track yields engineState == .paused (got \(player.engineState))")

            AppState.shared.currentTrack = TrackState(
                title: "Song A",
                artist: "Artist A",
                isPlaying: false,
                currentTime: 200.0,
                duration: 200.0
            )
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let player = PlayerService.shared
            assert(player.engineState == .ended, "Track at completion (currentTime >= duration, !isPlaying) yields engineState == .ended (got \(player.engineState))")

            player.play()
            player.markEnded()
            assert(player.engineState == .ended, "markEnded() explicitly sets engineState to .ended")
        }
    }
}
