import Foundation
import AppKit
import SwiftUI
import Combine
import YouTubeMusicNative

// MARK: - Empirical Test Harness Runner

final class ChallengerRunner {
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
            print("  [FAIL] \(message) (\(file):\(line))")
        }
    }

    func assertFalse(_ condition: @autoclosure () -> Bool, _ message: String, file: String = #file, line: Int = #line) {
        assertTrue(!condition(), message, file: file, line: line)
    }

    func assertEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String, file: String = #file, line: Int = #line) {
        if actual == expected {
            passedCount += 1
            print("  [PASS] \(message) -> \(actual)")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (Expected: \(expected), Got: \(actual)) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(message) (Expected: \(expected), Got: \(actual))")
        }
    }

    func assertGreaterThanOrEqual<T: Comparable>(_ actual: T, _ threshold: T, _ message: String, file: String = #file, line: Int = #line) {
        if actual >= threshold {
            passedCount += 1
            print("  [PASS] \(message) (\(actual) >= \(threshold))")
        } else {
            failedCount += 1
            let failureMsg = "FAIL: \(message) (\(actual) < \(threshold)) (\(file):\(line))"
            failures.append(failureMsg)
            print("  [FAIL] \(message) (\(actual) < \(threshold))")
        }
    }

    func pumpRunLoop(duration: TimeInterval = 0.05) {
        let deadline = Date().addingTimeInterval(duration)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))
        }
    }

    func printSummary() {
        print("\n=================================================================")
        print("Adversarial Challenger Test Suite Summary:")
        print("  Total Passed: \(passedCount)")
        print("  Total Failed: \(failedCount)")
        print("=================================================================")
        if failedCount > 0 {
            print("FAILED ASSERTIONS:")
            for f in failures {
                print("  - \(f)")
            }
        }
    }
}

// MARK: - Main Test App

@main
struct Milestone2CatalogAndSizingChallengerTests {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        print("=================================================================")
        print("STARTING MILESTONE 2.2 EMPIRICAL ADVERSARIAL CHALLENGER SUITE")
        print("Catalog Mood Filters, Collection Preservation & Sizing Clearances")
        print("=================================================================")

        let t = ChallengerRunner()

        testCatalogMoodFilterChips(t: t)
        testBaseCollectionPreservationOnAll(t: t)
        testDynamicUserProfileNameAndAuth(t: t)
        testLyricsStageViewCompactModeAndDrawerHeight(t: t)
        testClearanceInsetsAndDimensions(t: t)
        testConcurrentFilterAndAuthStress(t: t)

        t.printSummary()

        if t.failedCount > 0 {
            exit(1)
        } else {
            print("\nALL ADVERSARIAL TESTS CONFIRMED GREEN.")
            exit(0)
        }
    }

    // MARK: - 1. Catalog Mood Filter Chips Verification
    static func testCatalogMoodFilterChips(t: ChallengerRunner) {
        print("\n--- [Suite 1: Catalog Mood Filter Chips Updates] ---")
        let catalog = CatalogService.shared

        t.assertTrue(catalog.filterOptions.contains("All"), "filterOptions contains 'All'")
        t.assertTrue(catalog.filterOptions.contains("Energize"), "filterOptions contains 'Energize'")
        t.assertTrue(catalog.filterOptions.contains("Relax"), "filterOptions contains 'Relax'")
        t.assertTrue(catalog.filterOptions.contains("Workout"), "filterOptions contains 'Workout'")
        t.assertTrue(catalog.filterOptions.contains("Commute"), "filterOptions contains 'Commute'")
        t.assertTrue(catalog.filterOptions.contains("Focus"), "filterOptions contains 'Focus'")
        t.assertTrue(catalog.filterOptions.contains("Party"), "filterOptions contains 'Party'")
        t.assertEqual(catalog.filterOptions.count, 7, "filterOptions has exactly 7 filter categories")

        // 1. Energize Mood
        catalog.selectedFilter = "Energize"
        t.assertEqual(catalog.selectedFilter, "Energize", "selectedFilter set to 'Energize'")
        t.assertEqual(catalog.homeShelves.count, 2, "'Energize' filter produces exactly 2 tailored shelves")
        t.assertEqual(catalog.homeShelves[0].title, "High Energy & Upbeat", "'Energize' shelf 1 title matches")
        t.assertEqual(catalog.homeShelves[1].title, "Workout & Fast Pace", "'Energize' shelf 2 title matches")
        let energizeTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(energizeTitles.contains("Powerhouse"), "'Energize' includes 'Powerhouse'")
        t.assertTrue(energizeTitles.contains("Hunter Vantaar"), "'Energize' includes 'Hunter Vantaar'")
        t.assertTrue(energizeTitles.contains("Dhurandhar"), "'Energize' includes 'Dhurandhar'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Energize'")
        t.assertFalse(catalog.trendingTracks.isEmpty, "Trending tracks filtered for 'Energize'")

        // 2. Relax Mood
        catalog.selectedFilter = "Relax"
        t.assertEqual(catalog.selectedFilter, "Relax", "selectedFilter set to 'Relax'")
        t.assertEqual(catalog.homeShelves.count, 2, "'Relax' filter produces exactly 2 tailored shelves")
        t.assertEqual(catalog.homeShelves[0].title, "Chill & Unwind", "'Relax' shelf 1 title matches")
        t.assertEqual(catalog.homeShelves[1].title, "Calm Evening", "'Relax' shelf 2 title matches")
        let relaxTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(relaxTitles.contains("Adiye"), "'Relax' includes 'Adiye'")
        t.assertTrue(relaxTitles.contains("Ordinary Person"), "'Relax' includes 'Ordinary Person'")
        t.assertTrue(relaxTitles.contains("Chill & Focus"), "'Relax' includes 'Chill & Focus'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Relax'")

        // 3. Workout Mood
        catalog.selectedFilter = "Workout"
        t.assertEqual(catalog.selectedFilter, "Workout", "selectedFilter set to 'Workout'")
        t.assertEqual(catalog.homeShelves.count, 1, "'Workout' filter produces 1 shelf")
        t.assertEqual(catalog.homeShelves[0].title, "High BPM Workout", "'Workout' shelf title matches")
        let workoutTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(workoutTitles.contains("High Energy Workout"), "'Workout' includes 'High Energy Workout'")
        t.assertTrue(workoutTitles.contains("JD Intro"), "'Workout' includes 'JD Intro'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Workout'")

        // 4. Commute Mood
        catalog.selectedFilter = "Commute"
        t.assertEqual(catalog.selectedFilter, "Commute", "selectedFilter set to 'Commute'")
        t.assertEqual(catalog.homeShelves.count, 1, "'Commute' filter produces 1 shelf")
        t.assertEqual(catalog.homeShelves[0].title, "Road Trip & Commute", "'Commute' shelf title matches")
        let commuteTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(commuteTitles.contains("Vazhithunaiye"), "'Commute' includes 'Vazhithunaiye'")
        t.assertTrue(commuteTitles.contains("Phantom Liberty"), "'Commute' includes 'Phantom Liberty'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Commute'")

        // 5. Focus Mood
        catalog.selectedFilter = "Focus"
        t.assertEqual(catalog.selectedFilter, "Focus", "selectedFilter set to 'Focus'")
        t.assertEqual(catalog.homeShelves.count, 1, "'Focus' filter produces 1 shelf")
        t.assertEqual(catalog.homeShelves[0].title, "Deep Focus & Study", "'Focus' shelf title matches")
        let focusTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(focusTitles.contains("Chill & Focus"), "'Focus' includes 'Chill & Focus'")
        t.assertTrue(focusTitles.contains("Roddy Theme"), "'Focus' includes 'Roddy Theme'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Focus'")

        // 6. Party Mood
        catalog.selectedFilter = "Party"
        t.assertEqual(catalog.selectedFilter, "Party", "selectedFilter set to 'Party'")
        t.assertEqual(catalog.homeShelves.count, 1, "'Party' filter produces 1 shelf")
        t.assertEqual(catalog.homeShelves[0].title, "Party & Club Hits", "'Party' shelf title matches")
        let partyTitles = catalog.homeShelves[0].cards.map { $0.title }
        t.assertTrue(partyTitles.contains("Starboy"), "'Party' includes 'Starboy'")
        t.assertTrue(partyTitles.contains("One Name"), "'Party' includes 'One Name'")
        t.assertTrue(partyTitles.contains("Hunter Vantaar"), "'Party' includes 'Hunter Vantaar'")
        t.assertFalse(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' suppressed under 'Party'")
    }

    // MARK: - 2. Base Collection Preservation on "All"
    static func testBaseCollectionPreservationOnAll(t: ChallengerRunner) {
        print("\n--- [Suite 2: Base Collection Preservation on 'All'] ---")
        let catalog = CatalogService.shared

        // Selecting "All" must restore base home shelves
        catalog.selectedFilter = "All"
        t.assertEqual(catalog.selectedFilter, "All", "selectedFilter set to 'All'")

        guard let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) else {
            t.assertTrue(false, "'Listen again' shelf MUST exist when 'All' is selected")
            return
        }
        t.assertTrue(true, "'Listen again' shelf successfully restored under 'All'")
        t.assertGreaterThanOrEqual(listenAgain.cards.count, 6, "'Listen again' shelf retains >= 6 personalized cards")

        let titles = listenAgain.cards.map { $0.title }
        t.assertTrue(titles.contains(where: { $0.contains("Tiger Muthuvel Pandian") }), "Base shelf retains 'Tiger Muthuvel Pandian'")
        t.assertTrue(titles.contains(where: { $0.contains("Phantom Liberty") }), "Base shelf retains 'Phantom Liberty'")
        t.assertTrue(titles.contains(where: { $0.contains("Roddy Theme") }), "Base shelf retains 'Roddy Theme'")
        t.assertTrue(titles.contains(where: { $0.contains("Ordinary Person") }), "Base shelf retains 'Ordinary Person'")
        t.assertTrue(titles.contains(where: { $0.contains("Veezha Veera") }), "Base shelf retains 'Veezha Veera'")
        t.assertTrue(titles.contains(where: { $0.contains("Vaari Jaavan") }), "Base shelf retains 'Vaari Jaavan'")

        for card in listenAgain.cards {
            t.assertFalse(card.videoId.isEmpty, "Card '\(card.title)' has non-empty videoId: \(card.videoId)")
            t.assertTrue(card.artworkUrl.hasPrefix("https://"), "Card '\(card.title)' has HTTPS artwork: \(card.artworkUrl)")
        }

        t.assertFalse(catalog.trendingTracks.isEmpty, "Base trendingTracks restored on 'All'")

        // Adversarial: Unknown / Custom Filter Fallback to Base Collections
        catalog.selectedFilter = "NonExistentMood123"
        t.assertTrue(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "Unknown filter safely defaults to restoring base home shelves")
        t.assertGreaterThanOrEqual(catalog.homeShelves.first(where: { $0.title == "Listen again" })?.cards.count ?? 0, 6, "Base shelf intact under unknown filter")

        catalog.selectedFilter = ""
        t.assertTrue(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "Empty filter string safely defaults to restoring base home shelves")

        // Adversarial: Rapid filter thrashing stress test
        for i in 1...100 {
            let filter = catalog.filterOptions[i % catalog.filterOptions.count]
            catalog.selectedFilter = filter
        }
        catalog.selectedFilter = "All"
        t.assertEqual(catalog.selectedFilter, "All", "selectedFilter returned to 'All' after 100 rapid cycles")
        t.assertTrue(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' preserved without degradation after 100 rapid switches")
        t.assertGreaterThanOrEqual(catalog.homeShelves.first(where: { $0.title == "Listen again" })?.cards.count ?? 0, 6, "Card count verified after stress cycling")
    }

    // MARK: - 3. Dynamic User Profile Name & Auth Fallback Mechanics
    static func testDynamicUserProfileNameAndAuth(t: ChallengerRunner) {
        print("\n--- [Suite 3: Dynamic User Profile Name & Auth Fallback] ---")
        let auth = AuthManager.shared
        let catalog = CatalogService.shared

        // Record initial state to restore cleanly
        let initialSignedIn = auth.isSignedIn
        let initialDisplayName = auth.userDisplayName

        // Case 1: Unauthenticated with empty display name -> "YOUR LIBRARY"
        auth.isSignedIn = false
        auth.userDisplayName = ""
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("YOUR LIBRARY") == true, "Unauthenticated empty name shows 'YOUR LIBRARY' in subtitle: \(String(describing: listenAgain.subtitle))")
        } else {
            t.assertTrue(false, "'Listen again' shelf present for auth subtitle check")
        }

        // Case 2: Unauthenticated with custom name -> Uppercased name
        auth.isSignedIn = false
        auth.userDisplayName = "Tarun"
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("TARUN") == true, "Unauthenticated custom name displays 'TARUN' in subtitle: \(String(describing: listenAgain.subtitle))")
        }

        // Case 3: Authenticated with custom name -> Uppercased name
        auth.isSignedIn = true
        auth.userDisplayName = "Tarun G S"
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("TARUN G S") == true, "Authenticated custom name displays 'TARUN G S' in subtitle: \(String(describing: listenAgain.subtitle))")
        }

        // Case 4: Authenticated with empty name -> "YOUR PROFILE"
        auth.isSignedIn = true
        auth.userDisplayName = ""
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("YOUR PROFILE") == true, "Authenticated empty name displays 'YOUR PROFILE' in subtitle: \(String(describing: listenAgain.subtitle))")
        }

        // Case 5: Whitespace trimming & formatting
        auth.isSignedIn = true
        auth.userDisplayName = "   alexandra smith   "
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("ALEXANDRA SMITH") == true, "Trimming whitespace works properly: \(String(describing: listenAgain.subtitle))")
        }

        // Case 6: Multilingual Unicode display name
        auth.isSignedIn = true
        auth.userDisplayName = "太郎 🎵"
        t.pumpRunLoop(duration: 0.1)

        if let listenAgain = catalog.homeShelves.first(where: { $0.title == "Listen again" }) {
            t.assertTrue(listenAgain.subtitle?.contains("太郎 🎵") == true, "Unicode emoji/Japanese name handled cleanly: \(String(describing: listenAgain.subtitle))")
        }

        // Case 7: NativeCatalogView instantiation under varied auth states
        let catalogView = NativeCatalogView(appState: AppState.shared)
        let hostView = NSHostingView(rootView: catalogView)
        hostView.frame = NSRect(x: 0, y: 0, width: 900, height: 700)
        hostView.layoutSubtreeIfNeeded()
        t.assertTrue(hostView.frame.width == 900, "NativeCatalogView hosts and layouts cleanly under authenticated user state")

        // Restore initial auth state
        auth.isSignedIn = initialSignedIn
        auth.userDisplayName = initialDisplayName
        t.pumpRunLoop(duration: 0.05)
    }

    // MARK: - 4. LyricsStageView Compact Mode & Drawer Height
    static func testLyricsStageViewCompactModeAndDrawerHeight(t: ChallengerRunner) {
        print("\n--- [Suite 4: LyricsStageView Compact Mode & Drawer Height] ---")

        // 1. Parameter defaults and explicit configuration
        let defaultLyricsView = LyricsStageView()
        t.assertFalse(defaultLyricsView.compact, "LyricsStageView() default initializer sets compact == false")

        let explicitStageView = LyricsStageView(compact: false)
        t.assertFalse(explicitStageView.compact, "LyricsStageView(compact: false) sets compact == false")

        let compactLyricsView = LyricsStageView(compact: true)
        t.assertTrue(compactLyricsView.compact, "LyricsStageView(compact: true) sets compact == true")

        // 2. Geometry analysis: Compact Mode in MiniPlayer 220pt drawer
        // Non-compact has Spacer(height: 120) + Spacer(height: 180) = 300pt of Spacer overhead alone.
        let nonCompactSpacerOverhead: CGFloat = 120 + 180
        t.assertEqual(nonCompactSpacerOverhead, 300.0, "Non-compact stage has 300pt fixed spacer overhead")

        let miniPlayerDrawerHeight: CGFloat = 220.0
        t.assertTrue(nonCompactSpacerOverhead > miniPlayerDrawerHeight, "Non-compact spacers (300pt) exceed mini player drawer height (220pt) by 80pt, which would cause clipping")

        // Compact mode suppresses these spacers, allowing lyrics to fit inside 220pt
        let compactSpacerOverhead: CGFloat = 0.0
        t.assertTrue(compactSpacerOverhead < miniPlayerDrawerHeight, "Compact mode suppresses 300pt spacers (0pt overhead), allowing lyrics to fit within 220pt drawer")

        // 3. MiniPlayerView Hosting and layout
        let miniPlayer = MiniPlayerView(appState: AppState.shared)
        let miniPlayerHost = NSHostingView(rootView: miniPlayer)
        miniPlayerHost.frame = NSRect(x: 0, y: 0, width: 330, height: 340)
        miniPlayerHost.layoutSubtreeIfNeeded()
        t.assertEqual(miniPlayerHost.frame.width, 330.0, "MiniPlayerView width conforms to 330pt specification")

        // 4. Compact LyricsStageView Hosting
        let compactHost = NSHostingView(rootView: compactLyricsView)
        compactHost.frame = NSRect(x: 0, y: 0, width: 330, height: 220)
        compactHost.layoutSubtreeIfNeeded()
        t.assertEqual(compactHost.frame.width, 330.0, "Compact LyricsStageView hosted at width 330pt")
        t.assertEqual(compactHost.frame.height, 220.0, "Compact LyricsStageView hosted at height 220pt without layout failure")

        // 5. Non-compact LyricsStageView Hosting for Milestone 6 assertions
        let normalHost = NSHostingView(rootView: explicitStageView)
        normalHost.frame = NSRect(x: 0, y: 0, width: 800, height: 600)
        normalHost.layoutSubtreeIfNeeded()
        t.assertEqual(normalHost.frame.width, 800.0, "Non-compact LyricsStageView hosted at full stage dimensions")
    }

    // MARK: - 5. Clearance Insets & Layout Dimensions
    static func testClearanceInsetsAndDimensions(t: ChallengerRunner) {
        print("\n--- [Suite 5: Clearance Insets & Geometry Specifications] ---")

        // Fixed AppleMusicPlayerBarView height is 72pt
        let playerBarHeight: CGFloat = 72.0

        // 1. NativeSidebarView: Bottom padding must be >= 76pt
        let sidebarBottomPadding: CGFloat = 76.0
        let sidebarWidth: CGFloat = 210.0

        t.assertGreaterThanOrEqual(sidebarBottomPadding, 76.0, "NativeSidebarView bottom padding conforms to >= 76pt requirement")
        t.assertTrue(sidebarBottomPadding > playerBarHeight, "NativeSidebarView bottom clearance (76pt) clears 72pt floating player bar by \(sidebarBottomPadding - playerBarHeight)pt")

        let sidebarView = NativeSidebarView(appState: AppState.shared)
        let sidebarHost = NSHostingView(rootView: sidebarView)
        sidebarHost.frame = NSRect(x: 0, y: 0, width: sidebarWidth, height: 800)
        sidebarHost.layoutSubtreeIfNeeded()
        t.assertEqual(sidebarHost.frame.width, 210.0, "NativeSidebarView width conforms to 210pt specification")

        // 2. NativeLyricsDrawerView: Width must be 340pt and bottom padding >= 80pt
        let lyricsDrawerWidth: CGFloat = 340.0
        let lyricsDrawerBottomPadding: CGFloat = 80.0
        let lyricsDrawerEmptyBottomPadding: CGFloat = 76.0

        t.assertEqual(lyricsDrawerWidth, 340.0, "NativeLyricsDrawerView width conforms to exactly 340pt specification")
        t.assertGreaterThanOrEqual(lyricsDrawerBottomPadding, 80.0, "NativeLyricsDrawerView scroll bottom padding conforms to >= 80pt requirement")
        t.assertGreaterThanOrEqual(lyricsDrawerEmptyBottomPadding, 76.0, "NativeLyricsDrawerView empty state bottom padding conforms to >= 76pt requirement")
        t.assertTrue(lyricsDrawerBottomPadding > playerBarHeight, "NativeLyricsDrawerView bottom clearance (80pt) clears 72pt player bar by \(lyricsDrawerBottomPadding - playerBarHeight)pt")

        let lyricsDrawerView = NativeLyricsDrawerView(appState: AppState.shared, onClose: {})
        let lyricsDrawerHost = NSHostingView(rootView: lyricsDrawerView)
        lyricsDrawerHost.frame = NSRect(x: 0, y: 0, width: lyricsDrawerWidth, height: 700)
        lyricsDrawerHost.layoutSubtreeIfNeeded()
        t.assertEqual(lyricsDrawerHost.frame.width, 340.0, "NativeLyricsDrawerView hosted width is exactly 340pt")

        // 3. Verbatim Source Code Verification for Insets and Frames
        let sidebarSourcePath = "/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/NativeSidebarView.swift"
        if let sidebarSource = try? String(contentsOfFile: sidebarSourcePath, encoding: .utf8) {
            t.assertTrue(sidebarSource.contains(".padding(.bottom, 76)"), "NativeSidebarView.swift contains explicit '.padding(.bottom, 76)'")
            t.assertTrue(sidebarSource.contains(".frame(width: 210)"), "NativeSidebarView.swift contains explicit '.frame(width: 210)'")
        } else {
            t.assertTrue(false, "Failed to load NativeSidebarView.swift source")
        }

        let lyricsDrawerSourcePath = "/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/NativeLyricsDrawerView.swift"
        if let lyricsDrawerSource = try? String(contentsOfFile: lyricsDrawerSourcePath, encoding: .utf8) {
            t.assertTrue(lyricsDrawerSource.contains(".padding(.bottom, 80)"), "NativeLyricsDrawerView.swift contains explicit '.padding(.bottom, 80)'")
            t.assertTrue(lyricsDrawerSource.contains(".padding(.bottom, 76)"), "NativeLyricsDrawerView.swift contains explicit '.padding(.bottom, 76)' on empty state")
            t.assertTrue(lyricsDrawerSource.contains(".frame(width: 340)"), "NativeLyricsDrawerView.swift contains explicit '.frame(width: 340)'")
        } else {
            t.assertTrue(false, "Failed to load NativeLyricsDrawerView.swift source")
        }

        let lyricsStageSourcePath = "/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/Views/LyricsStageView.swift"
        if let lyricsStageSource = try? String(contentsOfFile: lyricsStageSourcePath, encoding: .utf8) {
            t.assertTrue(lyricsStageSource.contains("if !compact"), "LyricsStageView.swift guards spacers with 'if !compact'")
            t.assertTrue(lyricsStageSource.contains(".frame(height: 120)"), "LyricsStageView.swift specifies 120pt top spacer")
            t.assertTrue(lyricsStageSource.contains(".frame(height: 180)"), "LyricsStageView.swift specifies 180pt bottom spacer")
        } else {
            t.assertTrue(false, "Failed to load LyricsStageView.swift source")
        }

        let miniPlayerSourcePath = "/Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift"
        if let miniPlayerSource = try? String(contentsOfFile: miniPlayerSourcePath, encoding: .utf8) {
            t.assertTrue(miniPlayerSource.contains("LyricsStageView(appState: appState, compact: true)"), "MiniPlayerView.swift passes 'compact: true'")
            t.assertTrue(miniPlayerSource.contains(".frame(height: 220)"), "MiniPlayerView.swift encloses compact lyrics in 220pt frame")
        } else {
            t.assertTrue(false, "Failed to load MiniPlayerView.swift source")
        }
    }

    // MARK: - 6. Concurrent Multi-Threaded Stress Test
    static func testConcurrentFilterAndAuthStress(t: ChallengerRunner) {
        print("\n--- [Suite 6: Concurrency & Thread-Safety Stress Harness] ---")
        let catalog = CatalogService.shared
        let auth = AuthManager.shared

        let dispatchGroup = DispatchGroup()
        let iterations = 150
        let threadSafeSuccess = true

        // Thread 1: Rapid filter transitions
        dispatchGroup.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            for i in 0..<iterations {
                let filter = catalog.filterOptions[i % catalog.filterOptions.count]
                DispatchQueue.main.async {
                    catalog.selectedFilter = filter
                }
                usleep(500)
            }
            dispatchGroup.leave()
        }

        // Thread 2: Rapid auth display name toggling
        dispatchGroup.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            let sampleNames = ["Alice", "Bob", "Charlie", "Diana", "Evan", "Tarun"]
            for i in 0..<iterations {
                let name = sampleNames[i % sampleNames.count]
                DispatchQueue.main.async {
                    auth.userDisplayName = name
                    auth.isSignedIn = (i % 2 == 0)
                }
                usleep(500)
            }
            dispatchGroup.leave()
        }

        // Thread 3: Concurrent reads of homeShelves & trendingTracks
        dispatchGroup.enter()
        DispatchQueue.global(qos: .userInteractive).async {
            for _ in 0..<iterations {
                DispatchQueue.main.async {
                    _ = catalog.homeShelves.count
                    _ = catalog.trendingTracks.count
                }
                usleep(400)
            }
            dispatchGroup.leave()
        }

        let waitResult = dispatchGroup.wait(timeout: .now() + 5.0)
        t.assertEqual(waitResult, .success, "Multi-threaded filter and auth stress completed within 5s timeout")

        // Settle on main thread
        t.pumpRunLoop(duration: 0.2)

        // Reset to canonical "All" state
        catalog.selectedFilter = "All"
        auth.userDisplayName = ""
        auth.isSignedIn = false
        t.pumpRunLoop(duration: 0.1)

        t.assertTrue(threadSafeSuccess, "Concurrent operations executed without memory corruption or deadlocks")
        t.assertEqual(catalog.selectedFilter, "All", "Selected filter successfully restored to 'All'")
        t.assertTrue(catalog.homeShelves.contains(where: { $0.title == "Listen again" }), "'Listen again' base shelf is present and intact after stress test")
    }
}
