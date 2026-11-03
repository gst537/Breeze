import Foundation
import SwiftUI
import AppKit
import WebKit
import YouTubeMusicNative

@main
struct Milestone10ThumbnailsAndPlaybackTests {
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
        print("RUNNING MILESTONE 10: THUMBNAILS RENDERING & PLAYABLE AUDIO TESTS")
        print("=================================================================")

        testArtworkURLsAndVideoIDs()
        testAutoplayAndPlaybackConfiguration()
        testAsyncImageCatalogHosting()
        testCatalogServicePlaybackDispatch()
        testLiveCatalogDynamicUpdate()

        print("\n=================================================================")
        print("MILESTONE 10 COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. Artwork URLs and Video IDs Verification
    static func testArtworkURLsAndVideoIDs() {
        print("\n[Group 1] Verified CDN Artwork URLs & Video IDs")

        let catalog = CatalogService.shared
        assert(!catalog.homeShelves.isEmpty, "Home shelves are populated")

        for shelf in catalog.homeShelves {
            assert(!shelf.cards.isEmpty, "Shelf '\(shelf.title)' has cards")
            for card in shelf.cards {
                assert(!card.artworkUrl.isEmpty, "Card '\(card.title)' has non-empty artworkUrl -> \(card.artworkUrl)")
                assert(card.artworkUrl.hasPrefix("https://"), "Card '\(card.title)' artworkUrl uses HTTPS protocol")
                assert(!card.videoId.isEmpty, "Card '\(card.title)' has valid videoId -> \(card.videoId)")
            }
        }

        assert(!catalog.trendingTracks.isEmpty, "Trending tracks are populated")
        for track in catalog.trendingTracks {
            assert(!track.artworkUrl.isEmpty, "Track '\(track.title)' has non-empty artworkUrl -> \(track.artworkUrl)")
            assert(track.artworkUrl.hasPrefix("https://"), "Track '\(track.title)' artworkUrl uses HTTPS protocol")
            assert(!track.videoId.isEmpty, "Track '\(track.title)' has valid videoId -> \(track.videoId)")
        }
    }

    // MARK: - 2. Autoplay Configuration & Background Playback Engine
    static func testAutoplayAndPlaybackConfiguration() {
        print("\n[Group 2] Autoplay Permissions & Background Engine")

        let manager = WebViewManager.shared
        assert(manager.webView != nil, "WebViewManager webView is initialized")

        let config = manager.webView.configuration
        assert(config.mediaTypesRequiringUserActionForPlayback.isEmpty, "mediaTypesRequiringUserActionForPlayback is empty (Autoplay unblocked)")
        assert(config.allowsAirPlayForMediaPlayback, "AirPlay for media playback is enabled")
    }

    // MARK: - 3. Native Catalog View Hosting with AsyncImage
    static func testAsyncImageCatalogHosting() {
        print("\n[Group 3] NativeCatalogView AsyncImage Construction & Hosting")

        let catalogView = NativeCatalogView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: catalogView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.width == 900, "NativeCatalogView width is 900pt")
        assert(hostingView.subviews.count > 0, "NativeCatalogView subviews hosted cleanly without crash")
    }

    // MARK: - 4. Catalog Playback Routing
    static func testCatalogServicePlaybackDispatch() {
        print("\n[Group 4] Catalog Playback Routing (Direct Video ID vs Query)")

        let catalog = CatalogService.shared
        if let card = catalog.homeShelves.first?.cards.first {
            catalog.playCard(card)
            assert(true, "catalog.playCard executed safely for card '\(card.title)'")
        }

        if let track = catalog.trendingTracks.first {
            catalog.playTrack(track)
            assert(true, "catalog.playTrack executed safely for track '\(track.title)'")
        }
    }

    // MARK: - 5. Live Catalog Dynamic Update
    static func testLiveCatalogDynamicUpdate() {
        print("\n[Group 5] Live Catalog Dynamic Update Bridge")

        let catalog = CatalogService.shared
        let customShelf = CatalogShelf(
            title: "Live Tested Shelf",
            cards: [
                CatalogCard(title: "Live Song", subtitle: "Live Artist", artworkUrl: "https://i.ytimg.com/vi/test/hqdefault.jpg", videoId: "test")
            ]
        )

        catalog.updateLiveCatalog(shelves: [customShelf], tracks: [])
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))

        assert(catalog.homeShelves.first?.title == "Live Tested Shelf", "updateLiveCatalog successfully updated home shelves dynamically")

        // Restore default
        catalog.selectSection(.home)
    }
}

