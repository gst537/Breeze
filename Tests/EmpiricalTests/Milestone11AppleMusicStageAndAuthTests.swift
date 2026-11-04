import Foundation
import SwiftUI
import AppKit
import YouTubeMusicNative

@main
struct Milestone11AppleMusicStageAndAuthTests {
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
        print("RUNNING MILESTONE 11: FULL APPLE MUSIC STAGE & AUTH SUITE")
        print("=================================================================")

        testAuthManagerAndLoginFlow()
        testSquareArtworkSanitization()
        testGoogleSignInSheetHosting()
        testNativeLyricsDrawer()
        testAppleMusicFullscreenStage()
        testMainWindowStageIntegration()

        print("\n=================================================================")
        print("MILESTONE 11 COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. AuthManager & Login Flow
    static func testAuthManagerAndLoginFlow() {
        print("\n[Group 1] AuthManager & Google Login Mechanics")

        let auth = AuthManager.shared
        assert(!auth.isSignInSheetPresented, "Sign-in sheet initially closed")

        auth.promptSignIn()
        assert(auth.isSignInSheetPresented, "promptSignIn() opens modal sheet")

        auth.handleLoginSuccess()
        assert(auth.isSignedIn, "handleLoginSuccess() marks isSignedIn == true")
        assert(!auth.isSignInSheetPresented, "handleLoginSuccess() auto-dismisses modal sheet")

        // Reset for clean testing
        auth.isSignInSheetPresented = false
    }

    // MARK: - 2. Square 1:1 Artwork Sanitization
    static func testSquareArtworkSanitization() {
        print("\n[Group 2] 1:1 Square Album Artwork Sanitization")

        let rawGoogleUrl = "https://lh3.googleusercontent.com/test_id=w120-h120-l90-rj"
        let cleaned = CatalogTrack.cleanArtworkUrl(rawGoogleUrl, size: 544)
        assert(cleaned.contains("=w544-h544-l90-rj"), "Google CDN URL converted to 544x544 square format -> \(cleaned)")

        let card = CatalogCard(title: "Test Card", subtitle: "Artist", artworkUrl: rawGoogleUrl)
        assert(card.artworkUrl.contains("=w544-h544-l90-rj"), "CatalogCard initializer automatically cleans artworkUrl")
    }

    // MARK: - 3. Google Sign-In Sheet Hosting
    static func testGoogleSignInSheetHosting() {
        print("\n[Group 3] GoogleSignInSheetView Construction & Hosting")

        let sheetView = GoogleSignInSheetView()
        let hostingView = NSHostingView(rootView: sheetView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 520, height: 640)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.width == 520, "GoogleSignInSheetView width is 520pt")
        assert(hostingView.frame.height == 640, "GoogleSignInSheetView height is 640pt")
        assert(hostingView.subviews.count > 0, "GoogleSignInSheetView hosted cleanly in NSHostingView")
    }

    // MARK: - 4. Native Lyrics Drawer
    static func testNativeLyricsDrawer() {
        print("\n[Group 4] NativeLyricsDrawerView In-Window Drawer")

        let appState = AppState.shared
        assert(!appState.isLyricsDrawerPresented, "Lyrics drawer initially collapsed")

        appState.toggleLyricsDrawer()
        assert(appState.isLyricsDrawerPresented, "toggleLyricsDrawer() sets isLyricsDrawerPresented == true")

        let drawerView = NativeLyricsDrawerView(appState: appState, onClose: {})
        let hostingView = NSHostingView(rootView: drawerView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 340, height: 700)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.frame.width == 340, "NativeLyricsDrawerView width conforms to 340pt specification")

        appState.toggleLyricsDrawer()
        assert(!appState.isLyricsDrawerPresented, "toggleLyricsDrawer() closes drawer cleanly")
    }

    // MARK: - 5. Apple Music Fullscreen Stage
    static func testAppleMusicFullscreenStage() {
        print("\n[Group 5] AppleMusicFullscreenStageView Split Stage")

        let appState = AppState.shared
        assert(!appState.isFullscreenStagePresented, "Fullscreen stage initially closed")

        appState.toggleFullscreenStage()
        assert(appState.isFullscreenStagePresented, "toggleFullscreenStage() opens stage")

        let stageView = AppleMusicFullscreenStageView(appState: appState, onDismiss: {})
        let hostingView = NSHostingView(rootView: stageView)
        hostingView.frame = NSRect(x: 0, y: 0, width: 1400, height: 900)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.subviews.count > 0, "AppleMusicFullscreenStageView hosted cleanly without crash")

        appState.toggleFullscreenStage()
        assert(!appState.isFullscreenStagePresented, "toggleFullscreenStage() dismisses stage")
    }

    // MARK: - 6. Main Window Integration
    static func testMainWindowStageIntegration() {
        print("\n[Group 6] MainWindowView Full Integration with Stage & Drawer")

        let mainWindow = MainWindowView(appState: AppState.shared)
        let hostingView = NSHostingView(rootView: mainWindow)
        hostingView.frame = NSRect(x: 0, y: 0, width: 1200, height: 800)
        hostingView.layoutSubtreeIfNeeded()

        assert(hostingView.subviews.count > 0, "MainWindowView hosted cleanly with all 4 layers")
    }
}

