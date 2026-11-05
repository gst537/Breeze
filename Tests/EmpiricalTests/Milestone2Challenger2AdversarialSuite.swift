import Foundation
import AppKit
import SwiftUI
import Combine
import YouTubeMusicNative

@main
final class Milestone2Challenger2AdversarialSuite {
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
        print("RUNNING MILESTONE 2 CHALLENGER 2 ADVERSARIAL STRESS SUITE")
        print("=================================================================")

        await testSearchViewModelConcurrencyAndCancellation()
        await testPlayerServiceHighFrequencyPlaybackAndDeadlocks()
        await testHomeViewModelCorruptedUserDefaultsCacheInjection()
        await testLibraryViewModelConcurrencyAndAuthFlips()

        print("")
        print("=================================================================")
        print("Milestone 2 Challenger 2 Adversarial Stress Summary:")
        print("  Total Assertions: \(totalAssertions)")
        print("  Passed: \(passedAssertions)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("CRITICAL FAILURES:")
            for msg in failureMessages {
                print("  - \(msg)")
            }
            exit(1)
        } else {
            print("VERDICT: PASS - All Milestone 2 Challenger 2 Invariants Verified Cleanly.")
            exit(0)
        }
    }

    // MARK: - 1. SearchViewModel Concurrency & Cancellation
    static func testSearchViewModelConcurrencyAndCancellation() async {
        print("\n--- [Suite 1: SearchViewModel Concurrency & In-Flight Cancellation] ---")

        await MainActor.run {
            let vm = SearchViewModel.shared
            vm.clearSearch()

            assert(vm.query.isEmpty, "SearchViewModel initial query is empty")
            assert(vm.suggestions.isEmpty, "SearchViewModel initial suggestions are empty")
            assert(vm.searchResults.songs.isEmpty, "SearchViewModel initial search results are empty")

            // Test 1.1: Whitespace-only queries must not trigger search or pollute recents
            let initialRecentsCount = vm.recentSearches.count
            vm.executeSearch(query: "   \t\n  ")
            assert(!vm.isSearching, "Whitespace-only query does not engage isSearching")
            assert(vm.recentSearches.count == initialRecentsCount, "Whitespace-only query is not added to recent searches")

            // Test 1.2: Scope mapping invariants
            assert(SearchScope.all.filter == .all, "SearchScope.all maps to SearchFilter.all")
            assert(SearchScope.songs.filter == .songs, "SearchScope.songs maps to SearchFilter.songs")
            assert(SearchScope.albums.filter == .albums, "SearchScope.albums maps to SearchFilter.albums")
            assert(SearchScope.artists.filter == .artists, "SearchScope.artists maps to SearchFilter.artists")
            assert(SearchScope.playlists.filter == .playlists, "SearchScope.playlists maps to SearchFilter.playlists")
        }

        // Test 1.3: Rapid sequential query flood: 50 queries in rapid succession
        await MainActor.run {
            let vm = SearchViewModel.shared
            for i in 1...50 {
                vm.commitSearch(query: "FloodQuery_\(i)")
            }
            assert(vm.query == "FloodQuery_50", "Final committed query matches the last dispatched query")
            assert(vm.recentSearches.contains("FloodQuery_50"), "Recent searches contains final query")
        }

        pumpRunLoop(duration: 0.2)

        // Test 1.4: Asynchronous concurrent search queries from multiple concurrent Tasks
        await withTaskGroup(of: Void.self) { group in
            for i in 1...20 {
                let q = "TaskGroupQuery_\(i)"
                group.addTask {
                    await MainActor.run {
                        SearchViewModel.shared.executeSearch(query: q)
                    }
                }
            }
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let vm = SearchViewModel.shared
            assert(!vm.query.isEmpty, "Search query is non-empty after concurrent flood")
            vm.clearSearch()
            assert(vm.query.isEmpty, "clearSearch cleanly resets query after concurrent flood")
            assert(vm.searchResults.songs.isEmpty, "clearSearch cleanly resets searchResults")
            assert(vm.topResult == nil, "clearSearch cleanly resets topResult")
            assert(vm.errorMessage == nil, "clearSearch cleanly resets errorMessage")
        }
    }

    // MARK: - 2. PlayerService High-Frequency Playback State Transitions
    static func testPlayerServiceHighFrequencyPlaybackAndDeadlocks() async {
        print("\n--- [Suite 2: PlayerService High-Frequency Playback & Deadlock Freedom] ---")

        await MainActor.run {
            let player = PlayerService.shared

            // Test 2.1: Volume Clamping
            player.setVolume(1.0)
            assert(player.volume == 1.0, "PlayerService volume is 1.0")
            assert(!player.isMuted, "PlayerService is not muted at volume 1.0")

            player.setVolume(0.0)
            assert(player.volume == 0.0, "PlayerService volume clamps to 0.0")
            assert(player.isMuted, "PlayerService is muted when volume is 0.0")

            player.setVolume(-999.0)
            assert(player.volume == 0.0, "Negative volume clamps to 0.0")
            assert(player.isMuted, "Muted state maintained for negative volume")

            player.setVolume(999.0)
            assert(player.volume == 1.0, "Excessive volume clamps to 1.0")
            assert(!player.isMuted, "Muted is false for max volume")

            player.setVolume(0.75)
            assert(abs(player.volume - 0.75) < 0.001, "Fractional volume 0.75 set accurately")

            // Test 2.2: Seek Clamping
            player.seek(to: -100.0)
            assert(player.currentTime >= 0.0, "Negative seek clamped to >= 0.0")

            player.seek(to: 45.0)
            assert(player.currentTime == 45.0, "Valid seek to 45.0 updates currentTime")

            // Test 2.3: Queue bounds on empty queue
            player.loadAndPlay(videoId: "empty_q_track", queue: [])
            assert(player.queue.isEmpty, "Queue is empty")
            player.next() // Safe fallback
            player.previous() // Safe fallback
            assert(player.queueIndex == 0, "queueIndex remains bounded at 0 on empty queue")

            // Test 2.4: Queue bounds with multi-track queue
            let sampleQueue = [
                CatalogTrack(title: "Track 1", artist: "Artist 1", videoId: "vid_1"),
                CatalogTrack(title: "Track 2", artist: "Artist 2", videoId: "vid_2"),
                CatalogTrack(title: "Track 3", artist: "Artist 3", videoId: "vid_3")
            ]
            player.loadAndPlay(videoId: "vid_1", queue: sampleQueue)
            assert(player.queue.count == 3, "Queue contains 3 tracks")
            assert(player.queueIndex == 0, "queueIndex starts at 0")

            player.next()
            assert(player.queueIndex == 1, "next() advances queueIndex to 1")

            player.next()
            assert(player.queueIndex == 2, "next() advances queueIndex to 2")

            player.next() // At end of queue
            assert(player.queueIndex == 2, "next() at end of queue stays bounded at index 2")

            player.seek(to: 1.0)
            player.previous()
            assert(player.queueIndex == 1, "previous() steps back to index 1 when currentTime < 3.0")
        }

        // Test 2.5: High-frequency concurrent state transition flood (200 operations)
        let startTime = Date()
        let iterations = 200

        await withTaskGroup(of: Void.self) { group in
            for i in 0..<iterations {
                group.addTask {
                    let op = i % 7
                    await MainActor.run {
                        let player = PlayerService.shared
                        switch op {
                        case 0: player.play()
                        case 1: player.pause()
                        case 2: player.togglePlayPause()
                        case 3: player.seek(to: Double(i % 180))
                        case 4: player.setVolume(Double(i % 100) / 100.0)
                        case 5: player.next()
                        case 6: player.previous()
                        default: break
                        }
                    }
                }
            }
        }

        let elapsed = Date().timeIntervalSince(startTime)
        print("  [Perf] 200 high-frequency concurrent player operations completed in \(String(format: "%.3f", elapsed))s")

        await MainActor.run {
            let player = PlayerService.shared
            assert(elapsed < 5.0, "200 concurrent operations completed within 5s timeout without deadlock")
            assert(player.volume >= 0.0 && player.volume <= 1.0, "Volume remains clamped within [0, 1] after stress flood")
            assert(player.currentTime >= 0.0, "CurrentTime remains >= 0 after stress flood")

            // Test 2.6: AppState synchronization
            player.playTrack(
                videoId: "sync_verify_id",
                title: "Coherence Title",
                artist: "Coherence Artist",
                album: "Coherence Album",
                artworkUrl: "https://example.com/coherence.jpg"
            )

            assert(player.currentTrack.title == "Coherence Title", "PlayerService.currentTrack title is synchronized")
            assert(player.currentTrack.artist == "Coherence Artist", "PlayerService.currentTrack artist is synchronized")
            assert(AppState.shared.currentTrack.title == "Coherence Title", "AppState.shared.currentTrack title is synchronized")

            // Test 2.7: Whitespace and empty videoId resilience
            let priorState = player.engineState
            player.loadAndPlay(videoId: "   ")
            assert(player.engineState == priorState, "Empty or whitespace videoId is safely ignored without state change")
        }
    }

    // MARK: - 3. Corrupted UserDefaults Cache Injection for HomeViewModel
    static func testHomeViewModelCorruptedUserDefaultsCacheInjection() async {
        print("\n--- [Suite 3: HomeViewModel Corrupted UserDefaults Cache Injection] ---")

        let cacheKey = "YTM_HomeViewModel_Cache_v1"

        let originalCacheData = UserDefaults.standard.data(forKey: cacheKey)
        defer {
            if let orig = originalCacheData {
                UserDefaults.standard.set(orig, forKey: cacheKey)
            } else {
                UserDefaults.standard.removeObject(forKey: cacheKey)
            }
        }

        // Test 3.1: Valid Cache Serialization
        let sampleShelves = [
            CatalogShelf(title: "Valid Shelf 1", subtitle: "Subtitle", cards: [
                CatalogCard(title: "Card 1", subtitle: "Card Sub", videoId: "v1")
            ])
        ]
        let sampleTracks = [
            CatalogTrack(title: "Valid Track 1", artist: "Artist 1", videoId: "t1")
        ]
        let sampleCards = [
            CatalogCard(title: "Pick 1", subtitle: "Pick Sub", videoId: "p1")
        ]

        let validPayload = HomeCachePayload(
            shelves: sampleShelves,
            trendingTracks: sampleTracks,
            quickPicks: sampleCards,
            timestamp: Date()
        )

        let encodedValid = try? JSONEncoder().encode(validPayload)
        assert(encodedValid != nil, "HomeCachePayload serializes cleanly with JSONEncoder")

        let decodedValid = try? JSONDecoder().decode(HomeCachePayload.self, from: encodedValid!)
        assert(decodedValid != nil, "HomeCachePayload decodes cleanly with JSONDecoder")
        assert(decodedValid?.shelves.count == 1, "Decoded payload preserves shelf count")
        assert(decodedValid?.shelves.first?.title == "Valid Shelf 1", "Decoded shelf title matches")

        // Test 3.2: Adversarial Injection 1 - Random binary garbage
        let garbageBytes: [UInt8] = [0xDE, 0xAD, 0xBE, 0xEF, 0x00, 0xFF, 0x42, 0x99, 0xAA, 0x55]
        let garbageData = Data(garbageBytes)
        UserDefaults.standard.set(garbageData, forKey: cacheKey)

        await MainActor.run {
            let vm = HomeViewModel.shared
            assert(!vm.shelves.isEmpty, "HomeViewModel retains fallback shelves upon garbage cache data")
            assert(!vm.trendingTracks.isEmpty, "HomeViewModel retains fallback trending tracks upon garbage cache")
            assert(vm.errorMessage == nil, "No unhandled error thrown upon garbage cache decode")
        }

        // Test 3.3: Adversarial Injection 2 - Truncated JSON
        let truncatedJson = "{\"shelves\": [{\"id\": \"shelf_1\", \"title\": \"Broken".data(using: .utf8)!
        UserDefaults.standard.set(truncatedJson, forKey: cacheKey)

        await MainActor.run {
            let vm = HomeViewModel.shared
            assert(!vm.shelves.isEmpty, "HomeViewModel survives truncated JSON cache without crash")
        }

        // Test 3.4: Adversarial Injection 3 - Incompatible Schema Types
        let invalidTypesJson = "{\"shelves\": 12345, \"trendingTracks\": \"invalid_string\", \"quickPicks\": false}".data(using: .utf8)!
        UserDefaults.standard.set(invalidTypesJson, forKey: cacheKey)

        await MainActor.run {
            let vm = HomeViewModel.shared
            assert(!vm.shelves.isEmpty, "HomeViewModel survives invalid schema types without crash")
        }

        // Test 3.5: Adversarial Injection 4 - Empty JSON object
        let emptyJson = "{}".data(using: .utf8)!
        UserDefaults.standard.set(emptyJson, forKey: cacheKey)

        await MainActor.run {
            let vm = HomeViewModel.shared
            assert(!vm.shelves.isEmpty, "HomeViewModel survives empty JSON object cache without crash")
        }

        // Test 3.6: Adversarial Injection 5 - Valid JSON with empty arrays
        let emptyArraysPayload = HomeCachePayload(
            shelves: [],
            trendingTracks: [],
            quickPicks: [],
            timestamp: Date()
        )
        let emptyArraysData = try? JSONEncoder().encode(emptyArraysPayload)
        UserDefaults.standard.set(emptyArraysData, forKey: cacheKey)

        await MainActor.run {
            let vm = HomeViewModel.shared
            vm.selectFilter("All")
            assert(vm.selectedFilter == "All", "Selected filter is All")
            vm.selectFilter("Energize")
            assert(vm.selectedFilter == "Energize", "Selected filter is Energize")
            vm.selectFilter("NonExistentFilter")
            assert(vm.selectedFilter == "NonExistentFilter", "Unknown filter handled gracefully")
            vm.selectFilter("All")
        }

        // Test 3.7: Cache Key Deletion (nil data)
        UserDefaults.standard.removeObject(forKey: cacheKey)
        await MainActor.run {
            let vm = HomeViewModel.shared
            assert(vm.filterOptions.count == 7, "Filter options contains all 7 required filters")
            assert(vm.filterOptions == ["All", "Energize", "Relax", "Workout", "Commute", "Focus", "Party"], "Filter options list exactly matches specification")
        }
    }

    // MARK: - 4. LibraryViewModel Concurrency & Auth Flips
    static func testLibraryViewModelConcurrencyAndAuthFlips() async {
        print("\n--- [Suite 4: LibraryViewModel Concurrency & Auth Flips] ---")

        await MainActor.run {
            let vm = LibraryViewModel.shared

            // Test 4.1: Unauthenticated fallback invariant
            AuthManager.shared.isSignedIn = false
            assert(!AuthManager.shared.isSignedIn, "AuthManager isSignedIn is false after setting false")

            Task { @MainActor in
                await vm.fetchLibrary()
            }
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let vm = LibraryViewModel.shared
            assert(!vm.isLoading, "LibraryViewModel isLoading is false when unauthenticated")
            assert(vm.errorMessage == nil, "LibraryViewModel errorMessage is nil when unauthenticated")
            assert(!vm.likedTracks.isEmpty, "Unauthenticated library provides fallback liked tracks")
            assert(vm.playlists.count >= 2, "Unauthenticated library provides fallback curated playlists (count >= 2)")
            assert(vm.historyTracks.isEmpty, "Unauthenticated library has empty history tracks")
        }

        // Test 4.2: Rapid Concurrency Stress Across 50 Authentication Flips
        print("  [Stress] Executing 50 rapid auth flips with concurrent library fetch tasks...")
        for i in 1...50 {
            let flipToSignedIn = (i % 2 == 1)
            AuthManager.shared.isSignedIn = flipToSignedIn

            Task { @MainActor in
                if flipToSignedIn {
                    await LibraryViewModel.shared.fetchLibrary()
                } else {
                    await LibraryViewModel.shared.refresh()
                }
            }
        }

        pumpRunLoop(duration: 0.2)

        // Reset to signed out state and ensure invariant holds
        AuthManager.shared.isSignedIn = false
        await MainActor.run {
            let vm = LibraryViewModel.shared
            Task { @MainActor in
                await vm.fetchLibrary()
            }
        }

        pumpRunLoop(duration: 0.1)

        await MainActor.run {
            let vm = LibraryViewModel.shared
            assert(!AuthManager.shared.isSignedIn, "AuthManager is confirmed signed out")
            assert(!vm.likedTracks.isEmpty, "Fallback liked tracks intact after 50 auth flips")
            assert(vm.playlists.count >= 2, "Fallback playlists intact after 50 auth flips")
            assert(!vm.isLoading, "LibraryViewModel isLoading settles to false")
        }
    }
}
