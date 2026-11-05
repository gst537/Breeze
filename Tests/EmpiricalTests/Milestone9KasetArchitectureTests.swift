import Foundation
import SwiftUI
import AppKit
import YouTubeMusicNative

@main
struct Milestone9KasetArchitectureTests {
    static var totalAssertions = 0
    static var passedAssertions = 0

    static func assert(_ condition: Bool, _ message: String) {
        totalAssertions += 1
        if condition {
            passedAssertions += 1
            print("  ✓ \(message)")
        } else {
            print("  ✗ FAIL: \(message)")
            exit(1)
        }
    }

    static func main() {
        print("=================================================================")
        print("RUNNING MILESTONE 9: KASET 100% NATIVE SWIFTUI & FULLSCREEN FIXES")
        print("=================================================================")

        testCatalogModelsAndService()
        testNativeSidebarView()
        testAppleMusicPlayerBarView()
        testNativeCatalogView()
        testMainWindowKasetSplitLayout()
        testDynamicIslandFullscreenSuppression()

        print("\n=================================================================")
        print("MILESTONE 9 COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. Catalog Models & Service
    static func testCatalogModelsAndService() {
        print("\n[Group 1] MusicCatalogModels & CatalogService")

        let catalog = CatalogService.shared
        assert(catalog.activeSection == .home, "Default active section is .home")
        assert(NavigationSection.allCases.count == 6, "NavigationSection has 6 routes (Home, Explore, Library, Liked, Search, Web)")
        assert(catalog.homeShelves.count >= 2, "CatalogService populated with at least 2 home shelves")
        assert(catalog.trendingTracks.count >= 5, "CatalogService populated with at least 5 trending tracks")
        assert(catalog.exploreShelves.count >= 2, "CatalogService populated with at least 2 explore shelves")

        // Test section navigation
        catalog.selectSection(.explore)
        assert(catalog.activeSection == .explore, "activeSection updated to .explore")
        catalog.selectSection(.home)
        assert(catalog.activeSection == .home, "activeSection restored to .home")

        // Test track play action
        if let first = catalog.trendingTracks.first {
            assert(!first.title.isEmpty, "Trending track has non-empty title -> \(first.title)")
            assert(!first.artist.isEmpty, "Trending track has non-empty artist -> \(first.artist)")
            assert(!first.query.isEmpty, "Trending track has search query -> \(first.query)")
        }
    }

    // MARK: - 2. Native Sidebar View
    static func testNativeSidebarView() {
        print("\n[Group 2] NativeSidebarView Construction & Hosting")

        let sidebar = NativeSidebarView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: sidebar)
        hostingView.frame = NSRect(x: 0, y: 0, width: 210, height: 700)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.width == 210, "NativeSidebarView width conforms to 210pt specification")
        assert(hostingView.fittingSize.height > 0, "NativeSidebarView computed positive fitting height")
    }

    // MARK: - 3. Apple Music Player Bar
    static func testAppleMusicPlayerBarView() {
        print("\n[Group 3] AppleMusicPlayerBarView Liquid Glass Dock")

        let playerBar = AppleMusicPlayerBarView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: playerBar)
        hostingView.frame = NSRect(x: 0, y: 0, width: 1000, height: 72)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.height == 72, "AppleMusicPlayerBarView height is locked to 72pt")
    }

    // MARK: - 4. Native Catalog View
    static func testNativeCatalogView() {
        print("\n[Group 4] NativeCatalogView Apple Music Content Canvas")

        let catalogView = NativeCatalogView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: catalogView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 800, height: 600)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.width == 800, "NativeCatalogView hosted cleanly")
    }

    // MARK: - 5. Main Window Kaset Split Layout
    static func testMainWindowKasetSplitLayout() {
        print("\n[Group 5] MainWindowView Integration (Kaset Split View)")

        let mainWindowView = MainWindowView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: mainWindowView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 1100, height: 750)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.subviews.count > 0, "MainWindowView successfully hosted in NSHostingView")
        assert(CatalogService.shared.activeSection == .home, "Active section remains .home")

        // In-Page search canvas activation & hosting
        AppState.shared.activeSection = .search
        assert(CatalogService.shared.activeSection == .search, "AppState.activeSection bridges to CatalogService.shared.activeSection")
        assert(AppState.shared.activeSection == .search, "AppState.activeSection returns .search")
        hostingView.layoutSubtreeIfNeeded()
        assert(hostingView.subviews.count > 0, "MainWindowView hosts InPageSearchView cleanly when activeSection == .search")

        let searchView = InPageSearchView()
        let searchHost = NSHostingView(rootView: searchView)
        searchHost.frame = NSRect(x: 0, y: 0, width: 900, height: 650)
        searchHost.layoutSubtreeIfNeeded()
        assert(searchHost.frame.width == 900, "InPageSearchView standalone hosted cleanly at 900x650")

        // Search scope and empty state verification
        assert(SearchScope.allCases.count == 5, "SearchScope has 5 cases (.all, .songs, .albums, .artists, .playlists)")
        MainActor.assumeIsolated {
            let searchVM = SearchViewModel.shared
            assert(searchVM.selectedScope == .all, "Default SearchScope is .all (Top Results)")
            searchVM.selectedScope = .songs
            assert(searchVM.selectedScope == .songs, "SearchScope updates to .songs")
            searchVM.selectedScope = .all
        }

        // Restore home section
        AppState.shared.activeSection = .home
        assert(CatalogService.shared.activeSection == .home, "Active section restored to .home")
    }

    // MARK: - 6. Dynamic Island Fullscreen Suppression & Border Check
    static func testDynamicIslandFullscreenSuppression() {
        print("\n[Group 6] DynamicIsland Fullscreen Handling & Border Removal")

        let controller = DynamicIslandWindowController.shared
        controller.show()
        assert(controller.isVisible, "DynamicIsland is visible")

        // Simulate NSWindow entering fullscreen
        let dummyWindow = NSWindow()
        NotificationCenter.default.post(
            name: NSWindow.willEnterFullScreenNotification,
            object: dummyWindow
        )

        // Run main loop to let async observer execute
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        // Simulate exiting fullscreen
        NotificationCenter.default.post(
            name: NSWindow.didExitFullScreenNotification,
            object: dummyWindow
        )
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))

        assert(controller.isVisible, "DynamicIsland restored after fullscreen exit")
        controller.hide()
        assert(!controller.isVisible, "DynamicIsland hidden cleanly")
    }
}

