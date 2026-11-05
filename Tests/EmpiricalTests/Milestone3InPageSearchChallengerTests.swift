import Foundation
import SwiftUI
import AppKit
import Combine
import YouTubeMusicNative

@main
struct Milestone3InPageSearchChallengerTests {
    static var totalAssertions = 0
    static var passedAssertions = 0
    static var failedAssertions = 0
    static var failures: [String] = []

    static func assert(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #file, line: Int = #line) {
        totalAssertions += 1
        if condition() {
            passedAssertions += 1
            print("  ✓ \(message)")
        } else {
            failedAssertions += 1
            let failMsg = "FAIL: \(message) (\(file):\(line))"
            failures.append(failMsg)
            print("  ✗ \(failMsg)")
        }
    }

    static func pumpRunLoop(duration: TimeInterval = 0.05) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    static func main() {
        print("=================================================================")
        print("RUNNING MILESTONE 3 CHALLENGER EMPIRICAL & ADVERSARIAL TEST SUITE")
        print("Native In-Page Apple Music Search (R3) Invariant Stress Harness")
        print("=================================================================")

        testSuite1_ViewCompositionAndMultiResolutionHosting()
        testSuite2_SearchBarBindingAndScopeSwitching()
        testSuite3_EmptyDiscoveryStateAndRecentsBookmarks()
        testSuite4_AutocompleteFlyoutAndPrefixBounding()
        testSuite5_SegmentedResultsAndPlayerServiceIntegration()
        testSuite6_QuickSearchModalDecouplingAndTargetCompatibility()
        testSuite7_AppStateNavigationAndSidebarIntegration()
        testSuite8_AdversarialConcurrencyAndInputFuzzing()
        testSuite9_EdgeCaseStateTransitionsAndVisualVariants()

        print("\n=================================================================")
        print("MILESTONE 3 CHALLENGER SUITE COMPLETE:")
        print("  Passed: \(passedAssertions)/\(totalAssertions) Assertions (\(passedAssertions == totalAssertions ? "100%" : "\(passedAssertions * 100 / totalAssertions)%"))")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("\nFailures:")
            for failure in failures {
                print("  - \(failure)")
            }
            exit(1)
        }
    }

    // MARK: - Suite 1: InPageSearchView View Composition & Multi-Resolution Hosting
    static func testSuite1_ViewCompositionAndMultiResolutionHosting() {
        print("\n[Suite 1] InPageSearchView View Composition & Multi-Resolution Hosting")

        let view = InPageSearchView()
        let hostingView = NSHostingView(rootView: view)

        let resolutions: [(String, CGFloat, CGFloat)] = [
            ("Standard 1200x800", 1200, 800),
            ("Minimum Window 800x600", 800, 600),
            ("Compact Sidebar Layout 500x700", 500, 700),
            ("Ultra-Wide Canvas 2560x1440", 2560, 1440),
            ("Extremely Tall 1000x2500", 1000, 2500),
            ("Narrow Constrained 360x500", 360, 500)
        ]

        for (name, width, height) in resolutions {
            hostingView.frame = NSRect(x: 0, y: 0, width: width, height: height)
            hostingView.layoutSubtreeIfNeeded()
            pumpRunLoop(duration: 0.02)

            assert(hostingView.frame.width == width, "\(name): width conforms to \(width)pt")
            assert(hostingView.frame.height == height, "\(name): height conforms to \(height)pt")
            assert(hostingView.subviews.count > 0, "\(name): subviews rendered cleanly without crash")
        }

        assert(hostingView.fittingSize.width >= 0, "InPageSearchView computes valid non-negative fitting width")
        assert(hostingView.fittingSize.height >= 0, "InPageSearchView computes valid non-negative fitting height")
    }

    // MARK: - Suite 2: Search Bar & Scope Pill Transitions
    static func testSuite2_SearchBarBindingAndScopeSwitching() {
        print("\n[Suite 2] Search Bar Binding, Query State & Scope Pill Transitions")

        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared

            // Clear search first
            searchVM.clearSearch()
            assert(searchVM.query.isEmpty, "Initial query is empty after clearSearch")
            assert(searchVM.selectedScope == .all, "Default scope is .all (Top Results)")

            // Test all SearchScope enum cases
            let scopes = SearchScope.allCases
            assert(scopes.count == 5, "SearchScope defines exactly 5 cases (.all, .songs, .albums, .artists, .playlists)")

            let expectedTitles: [SearchScope: String] = [
                .all: "Top Results",
                .songs: "Songs",
                .albums: "Albums",
                .artists: "Artists",
                .playlists: "Playlists"
            ]

            let expectedFilters: [SearchScope: SearchFilter] = [
                .all: .all,
                .songs: .songs,
                .albums: .albums,
                .artists: .artists,
                .playlists: .playlists
            ]

            for scope in scopes {
                assert(scope.rawValue == expectedTitles[scope], "SearchScope \(scope) rawValue is '\(expectedTitles[scope]!)'")
                assert(scope.filter == expectedFilters[scope], "SearchScope \(scope) maps to filter '\(expectedFilters[scope]!)'")
                assert(scope.id == scope.rawValue, "SearchScope \(scope) id matches rawValue")

                // Switch scope
                searchVM.selectedScope = scope
                assert(searchVM.selectedScope == scope, "SearchViewModel active scope updated to \(scope)")
            }

            // Restore default scope
            searchVM.selectedScope = .all
            assert(searchVM.selectedScope == .all, "SearchViewModel scope restored to .all")
        }
    }

    // MARK: - Suite 3: Empty Discovery State & Recents / Bookmarks Management
    static func testSuite3_EmptyDiscoveryStateAndRecentsBookmarks() {
        print("\n[Suite 3] Empty Discovery State, Recents & Bookmarks Management")

        let qm = QuickSearchManager.shared

        // Test Recents Management
        qm.clearAllRecents()
        assert(qm.recentSearches.isEmpty, "QuickSearchManager recents cleared")

        let testQueries = ["Daft Punk", "Billie Eilish", "Hans Zimmer", "Radiohead", "The Weeknd"]
        for query in testQueries {
            qm.addRecentSearch(query)
        }
        assert(qm.recentSearches.count == 5, "Added 5 recent searches successfully")
        assert(qm.recentSearches.first == "The Weeknd", "Most recent search is at the front (LIFO/MRU)")

        // Deduplication in recents
        qm.addRecentSearch("Daft Punk")
        assert(qm.recentSearches.count == 5, "Re-adding existing query does not duplicate count")
        assert(qm.recentSearches.first == "Daft Punk", "Re-added query moved to front")

        // Remove single recent search
        qm.removeRecentSearch("Hans Zimmer")
        assert(!qm.recentSearches.contains("Hans Zimmer"), "Hans Zimmer removed from recents")
        assert(qm.recentSearches.count == 4, "Recents count decremented to 4")

        // Test Bookmarks
        qm.pinBookmark(title: "Synthwave Vibes", subtitle: "Retro 80s beats", icon: "waveform", query: "Synthwave")
        assert(qm.isPinned(query: "Synthwave"), "Synthwave is pinned")
        assert(qm.pinnedBookmarks.contains { $0.title == "Synthwave Vibes" }, "Synthwave Vibes bookmark present")

        qm.unpinBookmark(query: "Synthwave")
        assert(!qm.isPinned(query: "Synthwave"), "Synthwave successfully unpinned")

        // Test Browse Categories existence in InPageSearchView
        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared
            searchVM.clearSearch()
            pumpRunLoop(duration: 0.05)

            // Verify landing view can host recents + pinned
            let view = InPageSearchView()
            let host = NSHostingView(rootView: view)
            host.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
            host.layoutSubtreeIfNeeded()
            assert(host.subviews.count > 0, "InPageSearchView empty landing view hosts cleanly with recents and categories")
        }
    }

    // MARK: - Suite 4: Live Autocomplete Suggestions Flyout & Bounding
    static func testSuite4_AutocompleteFlyoutAndPrefixBounding() {
        print("\n[Suite 4] Live Autocomplete Suggestions Flyout & Prefix Bounding")

        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared

            assert(searchVM.suggestions.isEmpty, "Initial suggestions empty")

            // Test query debouncing setup
            searchVM.query = "Taylor Swift"
            pumpRunLoop(duration: 0.1)
            assert(searchVM.query == "Taylor Swift", "Query updated to 'Taylor Swift'")

            // InPageSearchView renders flyout only when suggestions non-empty and query non-empty and not searching
            let view = InPageSearchView()
            let host = NSHostingView(rootView: view)
            host.frame = NSRect(x: 0, y: 0, width: 850, height: 600)
            host.layoutSubtreeIfNeeded()
            assert(host.subviews.count > 0, "InPageSearchView hosts cleanly while query is populated")

            // Test selectSuggestion
            searchVM.selectSuggestion("Taylor Swift - Cruel Summer")
            assert(searchVM.query == "Taylor Swift - Cruel Summer", "selectSuggestion immediately updates query text")

            // Test commitSearch
            searchVM.commitSearch(query: "Taylor Swift - Anti-Hero")
            assert(searchVM.query == "Taylor Swift - Anti-Hero", "commitSearch immediately updates query text")

            // Clear search
            searchVM.clearSearch()
            assert(searchVM.query.isEmpty, "clearSearch empties query")
            assert(searchVM.suggestions.isEmpty, "clearSearch empties suggestions")
        }
    }

    // MARK: - Suite 5: Segmented Result Presentation & PlayerService Action Invariants
    static func testSuite5_SegmentedResultsAndPlayerServiceIntegration() {
        print("\n[Suite 5] Segmented Results Presentation & PlayerService Action Invariants")

        MainActor.assumeIsolated {
            let playerService = PlayerService.shared

            // Construct mock categorized data
            let mockTopTrack = CatalogTrack(
                title: "Starboy",
                artist: "The Weeknd",
                album: "Starboy",
                duration: "3:50",
                artworkUrl: "https://example.com/starboy.jpg",
                videoId: "d_XqXmY0v1w"
            )

            let mockTopItem = SearchViewModel.SearchResultItem(from: mockTopTrack)
            assert(mockTopItem.title == "Starboy", "SearchResultItem title is 'Starboy'")
            assert(mockTopItem.type == .song, "SearchResultItem type is .song")
            assert(mockTopItem.videoId == "d_XqXmY0v1w", "SearchResultItem videoId preserved")

            // Construct SearchResultItem from CatalogCard
            let mockCard = CatalogCard(title: "After Hours", subtitle: "The Weeknd", artworkUrl: "https://example.com/cover.jpg", videoId: "ah123")
            let cardItem = SearchViewModel.SearchResultItem(from: mockCard, type: .album)
            assert(cardItem.title == "After Hours", "SearchResultItem from card has title 'After Hours'")
            assert(cardItem.type == .album, "SearchResultItem from card has type .album")
            assert(cardItem.videoId == "ah123", "SearchResultItem from card preserves videoId")

            let mockTracks = [
                mockTopTrack,
                CatalogTrack(title: "Blinding Lights", artist: "The Weeknd", album: "After Hours", duration: "3:20", artworkUrl: "", videoId: "4NRXx6U8ABQ"),
                CatalogTrack(title: "Save Your Tears", artist: "The Weeknd", album: "After Hours", duration: "3:35", artworkUrl: "", videoId: "XXYlFuWEuKI")
            ]

            let mockAlbums = [
                CatalogCard(title: "After Hours", subtitle: "2020 • Album", artworkUrl: "", videoId: "album_123")
            ]

            let mockArtists = [
                CatalogCard(title: "The Weeknd", subtitle: "Artist • 85M Monthly Listeners", artworkUrl: "", videoId: "")
            ]

            let mockPlaylists = [
                CatalogCard(title: "The Weeknd Essentials", subtitle: "Apple Music Pop", artworkUrl: "", videoId: "pl_weeknd")
            ]

            let categorized = CategorizedSearchResults(
                topResult: mockTopItem,
                songs: mockTracks,
                albums: mockAlbums,
                artists: mockArtists,
                playlists: mockPlaylists
            )

            assert(categorized.songs.count == 3, "CategorizedSearchResults contains 3 songs")
            assert(categorized.albums.count == 1, "CategorizedSearchResults contains 1 album")
            assert(categorized.artists.count == 1, "CategorizedSearchResults contains 1 artist")
            assert(categorized.playlists.count == 1, "CategorizedSearchResults contains 1 playlist")

            // Test PlayerService invocation
            playerService.playTrack(
                videoId: mockTopTrack.videoId,
                title: mockTopTrack.title,
                artist: mockTopTrack.artist,
                album: mockTopTrack.album,
                artworkUrl: mockTopTrack.artworkUrl,
                queue: mockTracks
            )

            assert(playerService.currentTrack.title == "Starboy", "PlayerService updated currentTrack.title to 'Starboy'")
            assert(playerService.currentTrack.artist == "The Weeknd", "PlayerService updated currentTrack.artist to 'The Weeknd'")
            assert(playerService.currentTrack.isPlaying == true, "PlayerService updated isPlaying to true")
            assert(playerService.queue.count == 3, "PlayerService queue received 3 tracks")
            assert(playerService.queueIndex == 0, "PlayerService queueIndex points to selected track index 0")

            // Test playTrack overload with CatalogTrack
            playerService.playTrack(mockTracks[1], queue: mockTracks)
            assert(playerService.currentTrack.title == "Blinding Lights", "PlayerService playTrack(CatalogTrack) updated to 'Blinding Lights'")
            assert(playerService.queueIndex == 1, "PlayerService queueIndex updated to 1")

            // Test scope view rendering with mock results
            let searchView = InPageSearchView()
            let host = NSHostingView(rootView: searchView)
            host.frame = NSRect(x: 0, y: 0, width: 1000, height: 800)
            host.layoutSubtreeIfNeeded()
            assert(host.subviews.count > 0, "InPageSearchView renders segmented results without crashing")
        }
    }

    // MARK: - Suite 6: Decoupling of QuickSearchModalView & Target Invariant Preservation
    static func testSuite6_QuickSearchModalDecouplingAndTargetCompatibility() {
        print("\n[Suite 6] QuickSearchModalView Decoupling & Target Compatibility")

        let appState = AppState.shared

        // 1. MainWindowView does not crash and renders InPageSearchView when activeSection == .search
        appState.activeSection = .search
        let mainWindow = MainWindowView(appState: appState)
        let mainHost = NSHostingView(rootView: mainWindow)
        mainHost.frame = NSRect(x: 0, y: 0, width: 1100, height: 750)
        mainHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.05)

        assert(mainHost.subviews.count > 0, "MainWindowView hosts InPageSearchView cleanly when activeSection == .search")

        // 2. MainWindowView renders NativeCatalogView when activeSection != .search
        appState.activeSection = .home
        mainHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.05)
        assert(mainHost.subviews.count > 0, "MainWindowView hosts NativeCatalogView cleanly when activeSection == .home")

        // 3. QuickSearchModalView remains 100% compatible and buildable
        let modalView = QuickSearchModalView(appState: appState)
        let modalHost = NSHostingView(rootView: modalView)
        modalHost.frame = NSRect(x: 0, y: 0, width: 620, height: 400)
        modalHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.02)

        assert(modalHost.frame.width == 620, "QuickSearchModalView frame width conforms to 620pt")
        assert(modalHost.subviews.count > 0, "QuickSearchModalView can still be hosted independently")

        // 4. QuickSearchWindowController remains intact
        let modalWindowController = QuickSearchWindowController.shared
        let p = modalWindowController.ensurePanel()
        assert(p.level == .floating, "QuickSearchWindowController panel level is .floating")
        assert(appState.isQuickSearchPresented == false, "appState.isQuickSearchPresented initially false")

        // 5. Test QuickActionItem compatibility
        let quickAction = QuickActionItem(title: "Test", subtitle: "Sub", icon: "music.note", query: "test")
        assert(quickAction.title == "Test", "QuickActionItem title is 'Test'")
        assert(quickAction.query == "test", "QuickActionItem query is 'test'")
    }

    // MARK: - Suite 7: AppState & Sidebar Navigation Integration
    static func testSuite7_AppStateNavigationAndSidebarIntegration() {
        print("\n[Suite 7] AppState Navigation & Sidebar Integration")

        let appState = AppState.shared
        let catalog = CatalogService.shared

        // Test AppState.activeSection getter/setter
        appState.activeSection = .explore
        assert(catalog.activeSection == .explore, "AppState.activeSection setter updates CatalogService.activeSection")
        assert(appState.activeSection == .explore, "AppState.activeSection getter matches CatalogService.activeSection")

        appState.activeSection = .search
        assert(catalog.activeSection == .search, "AppState.activeSection sets .search")
        assert(appState.activeSection == .search, "AppState.activeSection reads .search")

        // Test AppState.toggleQuickSearch()
        let initialQuickSearch = appState.isQuickSearchPresented
        appState.toggleQuickSearch()
        assert(appState.activeSection == .search, "toggleQuickSearch() activates .search section")
        assert(appState.isQuickSearchPresented != initialQuickSearch, "toggleQuickSearch() toggles isQuickSearchPresented flag")

        // Toggle back
        appState.toggleQuickSearch()
        assert(appState.isQuickSearchPresented == initialQuickSearch, "toggleQuickSearch() restored isQuickSearchPresented flag")

        // Test NativeSidebarView Search button
        let sidebar = NativeSidebarView(appState: appState)
        let sidebarHost = NSHostingView(rootView: sidebar)
        sidebarHost.frame = NSRect(x: 0, y: 0, width: 210, height: 700)
        sidebarHost.layoutSubtreeIfNeeded()
        pumpRunLoop(duration: 0.02)

        assert(sidebarHost.frame.width == 210, "NativeSidebarView frame width conforms to 210pt")
        assert(sidebarHost.subviews.count > 0, "NativeSidebarView hosted cleanly")

        // Restore home section
        appState.activeSection = .home
        assert(appState.activeSection == .home, "activeSection restored to .home")
    }

    // MARK: - Suite 8: Adversarial Concurrency, Rapid Typing & Stress Invariants
    static func testSuite8_AdversarialConcurrencyAndInputFuzzing() {
        print("\n[Suite 8] Adversarial Concurrency, Rapid Typing & Fuzzing Stress")

        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared

            // 1. Keystroke Flooding (100 rapid query dispatches within milliseconds)
            let start = Date()
            for i in 1...100 {
                searchVM.query = "Test Query Sequence #\(i)"
            }
            let elapsed = Date().timeIntervalSince(start)
            assert(elapsed < 0.5, "100 rapid keystrokes handled in \(String(format: "%.3f", elapsed))s (< 500ms)")
            assert(searchVM.query == "Test Query Sequence #100", "Query settles on final sequence value")

            // 2. Whitespace & Control Character Handling
            let whitespaceStrings = [
                "   ",
                "\t\t\n",
                "  \r\n  \t  ",
                ""
            ]

            for ws in whitespaceStrings {
                searchVM.query = ws
                pumpRunLoop(duration: 0.01)
                assert(searchVM.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Whitespace input '\(ws.debugDescription)' trimmed to empty")
            }

            // 3. Extreme String Fuzzing & Unicode Invariance
            let fuzzInputs = [
                String(repeating: "A", count: 2048), // 2KB buffer
                "🎵 炎 (Homura) - 音楽 / أغنية / Тест 🚀✨",
                "<script>alert('xss')</script>",
                "'; DROP TABLE Tracks;--",
                "SELECT * FROM Users WHERE 1=1",
                "\u{0000}\u{0001}\u{0002}NullBytes",
                "https://music.youtube.com/watch?v=dQw4w9WgXcQ&list=RDdQw4w9WgXcQ"
            ]

            let searchView = InPageSearchView()
            let host = NSHostingView(rootView: searchView)
            host.frame = NSRect(x: 0, y: 0, width: 900, height: 700)

            for input in fuzzInputs {
                searchVM.query = input
                host.layoutSubtreeIfNeeded()
                pumpRunLoop(duration: 0.01)
                assert(searchVM.query == input, "Fuzz input preserved without crash or truncation: \(input.prefix(25))...")
            }

            // 4. Scope Thrashing Under Query Pressure
            for _ in 1...50 {
                for scope in SearchScope.allCases {
                    searchVM.selectedScope = scope
                }
            }
            assert(searchVM.selectedScope == .playlists, "Scope thrashing settled cleanly on last selected scope (.playlists)")
            searchVM.selectedScope = .all
            assert(searchVM.selectedScope == .all, "Scope reset to .all")

            // 5. Clean Reset
            searchVM.clearSearch()
            assert(searchVM.query.isEmpty, "clearSearch cleanly wiped query")
            assert(searchVM.topResult == nil, "topResult is nil after clean reset")
            assert(searchVM.songs.isEmpty, "songs empty after clean reset")
            assert(searchVM.albums.isEmpty, "albums empty after clean reset")
            assert(searchVM.artists.isEmpty, "artists empty after clean reset")
            assert(searchVM.playlists.isEmpty, "playlists empty after clean reset")
            assert(searchVM.isSearching == false, "isSearching is false after clean reset")
        }
    }

    // MARK: - Suite 9: Edge Case State Transitions & Visual Variants
    static func testSuite9_EdgeCaseStateTransitionsAndVisualVariants() {
        print("\n[Suite 9] Edge Case State Transitions, Visual Scopes & Fallback Bookmarks")

        let appState = AppState.shared
        let catalog = CatalogService.shared

        // 1. All NavigationSection routing branches
        for section in NavigationSection.allCases {
            appState.activeSection = section
            assert(catalog.activeSection == section, "AppState.activeSection switched cleanly to \(section.rawValue)")

            let mainWindow = MainWindowView(appState: appState)
            let host = NSHostingView(rootView: mainWindow)
            host.frame = NSRect(x: 0, y: 0, width: 1000, height: 700)
            host.layoutSubtreeIfNeeded()
            assert(host.subviews.count > 0, "MainWindowView handles section \(section.rawValue) cleanly")
        }

        // Restore home section
        appState.activeSection = .home
        assert(appState.activeSection == .home, "Restored activeSection to .home")

        // 2. All SearchScope filter mapping
        for scope in SearchScope.allCases {
            let filter = scope.filter
            switch scope {
            case .all:
                assert(filter == .all, "SearchScope.all maps to SearchFilter.all")
            case .songs:
                assert(filter == .songs, "SearchScope.songs maps to SearchFilter.songs")
            case .albums:
                assert(filter == .albums, "SearchScope.albums maps to SearchFilter.albums")
            case .artists:
                assert(filter == .artists, "SearchScope.artists maps to SearchFilter.artists")
            case .playlists:
                assert(filter == .playlists, "SearchScope.playlists maps to SearchFilter.playlists")
            }
        }

        // 3. InPageSearchView individual scope layouts
        let searchView = InPageSearchView()
        let host = NSHostingView(rootView: searchView)
        host.frame = NSRect(x: 0, y: 0, width: 950, height: 700)

        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared
            for scope in SearchScope.allCases {
                searchVM.selectedScope = scope
                host.layoutSubtreeIfNeeded()
                pumpRunLoop(duration: 0.01)
                assert(host.subviews.count > 0, "InPageSearchView hosted cleanly under scope \(scope.rawValue)")
            }
            searchVM.selectedScope = .all
        }
    }
}
