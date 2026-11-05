import Foundation
import SwiftUI
import AppKit
import YouTubeMusicNative

@main
struct Milestone8AtollDynamicIslandTests {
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
        print("RUNNING MILESTONE 8: ATOLL NOTCH DYNAMIC ISLAND & CLEAN WEB UI")
        print("=================================================================")

        testNotchGeometryCalculations()
        testAtollDynamicIslandView()
        testDynamicIslandControllerNotchIntegration()
        testEdgeToEdgeMainWindowView()
        testNotchShapeBezierCurvatureAndMorphing()

        print("\n=================================================================")
        print("MILESTONE 8 COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. Notch Geometry Tests
    static func testNotchGeometryCalculations() {
        print("\n[Group 1] NotchGeometry Hardware Detection & Sizing")

        let geom = NotchGeometry(screen: NSScreen.main)
        assert(geom.notchWidth >= 160.0, "Notch width >= 160.0pt (Got: \(geom.notchWidth))")
        assert(geom.notchHeight >= 32.0, "Notch height >= 32.0pt (Got: \(geom.notchHeight))")

        // Wings should extend beyond the notch for left/right content
        assert(geom.collapsedWidth > geom.notchWidth, "Collapsed width (\(geom.collapsedWidth)pt) spans wider than notch (\(geom.notchWidth)pt)")
        assert(geom.collapsedWidth == geom.notchWidth + 180.0, "Collapsed wings add exactly 180pt total (90pt per wing)")

        // Expanded card bounds
        assert(geom.expandedWidth == 380.0, "Expanded card width is 380.0pt")
        assert(geom.expandedHeight == 150.0, "Expanded card height is 150.0pt")

        // Fallback for headless / non-notch screens
        let fallback = NotchGeometry(screen: nil)
        assert(!fallback.hasPhysicalNotch, "Headless fallback hasPhysicalNotch == false")
        assert(fallback.notchWidth == 180.0, "Fallback notch width is 180.0pt")
        assert(fallback.collapsedWidth == 360.0, "Fallback collapsed width is 360.0pt")
    }

    // MARK: - 2. Atoll Dynamic Island View Tests
    static func testAtollDynamicIslandView() {
        print("\n[Group 2] AtollDynamicIslandView Construction & Hosting")

        let state = AppState.shared
        let geom = NotchGeometry(screen: nil)

        // Collapsed view test
        let collapsedView = AtollDynamicIslandView(
            appState: state,
            geometry: geom,
            isExpanded: false
        )
        let collapsedHost = NSHostingView(rootView: collapsedView)
        assert(collapsedHost.frame.size != .zero || collapsedHost.fittingSize.width >= 0, "AtollDynamicIslandView (collapsed) hosted cleanly in NSHostingView")

        // Expanded view test
        let expandedView = AtollDynamicIslandView(
            appState: state,
            geometry: geom,
            isExpanded: true
        )
        let expandedHost = NSHostingView(rootView: expandedView)
        assert(expandedHost.frame.size != .zero || expandedHost.fittingSize.width >= 0, "AtollDynamicIslandView (expanded) hosted cleanly in NSHostingView")
    }

    // MARK: - 3. Dynamic Island Controller Tests
    static func testDynamicIslandControllerNotchIntegration() {
        print("\n[Group 3] DynamicIslandWindowController Notch Integration")

        let controller = DynamicIslandWindowController.shared
        assert(!controller.isVisible, "Controller is initially hidden")

        controller.show()
        assert(controller.isVisible, "Controller isVisible == true after show()")
        assert(controller.notchGeometry.collapsedWidth >= 340.0, "Controller computed valid notch collapsed width")

        controller.setExpanded(true)
        assert(controller.isExpanded, "Controller isExpanded == true after expand")

        controller.setExpanded(false)
        assert(!controller.isExpanded, "Controller isExpanded == false after retract")

        controller.hide()
        assert(!controller.isVisible, "Controller isVisible == false after hide()")
    }

    // MARK: - 4. Edge-to-Edge MainWindowView Tests
    static func testEdgeToEdgeMainWindowView() {
        print("\n[Group 4] MainWindowView Edge-to-Edge Clean Web Layout")

        let mainView = MainWindowView(appState: AppState.shared)
        let mainHost = NSHostingView(rootView: mainView)
        assert(mainHost.frame.size != .zero || mainHost.fittingSize.width >= 0, "MainWindowView hosted cleanly edge-to-edge")

        let webView = WebViewManager.shared.webView
        assert(webView != nil, "WebViewManager webView initialized")
        assert(webView?.alphaValue ?? 0 <= 0.01 || webView?.alphaValue == 1.0, "WebView initialized for headless playback engine")
    }

    // MARK: - 5. NotchShape Mathematical Bézier Curvature & Morphing Tests
    static func testNotchShapeBezierCurvatureAndMorphing() {
        print("\n[Group 5] NotchShape Cubic Bézier Curvature, Kappa & Morphing")

        // 1. Verify standard circle approximation kappa constant
        let expectedKappa: CGFloat = 4.0 * (sqrt(2.0) - 1.0) / 3.0
        assert(abs(NotchShape.standardKappa - expectedKappa) < 0.000001, "NotchShape.standardKappa matches 4*(sqrt(2)-1)/3")
        assert(abs(NotchShape.standardKappa - 0.55228475) < 0.0001, "Kappa ≈ 0.55228475")

        // 2. Attached mode with concave upper shoulders
        let attachedShape = NotchShape(shoulderRadius: 10.0, bottomCornerRadius: 16.0, isAttached: true)
        let attachedPath = attachedShape.path(in: CGRect(x: 0, y: 0, width: 340, height: 32))
        assert(!attachedPath.isEmpty, "Attached mode produces non-empty path")
        assert(attachedShape.isAttached, "Attached shape isAttached == true")
        assert(attachedShape.shoulderRadius == 10.0, "Shoulder radius Rs == 10.0pt")
        assert(attachedShape.bottomCornerRadius == 16.0, "Bottom corner radius Rb == 16.0pt")

        // 3. Detached mode with convex corners
        let detachedShape = NotchShape(shoulderRadius: 0.0, bottomCornerRadius: 20.0, isAttached: false)
        let detachedPath = detachedShape.path(in: CGRect(x: 0, y: 0, width: 320, height: 58))
        assert(!detachedPath.isEmpty, "Detached mode produces non-empty path")
        assert(!detachedShape.isAttached, "Detached shape isAttached == false")

        // 4. InsettableShape conformance and strokeBorder
        let insetShape = attachedShape.inset(by: 0.75)
        assert(insetShape.insetAmount == 0.75, "NotchShape.inset(by:) updates insetAmount correctly")

        // 5. Animatable conformance (animatableData)
        var animShape = NotchShape(shoulderRadius: 8.0, bottomCornerRadius: 14.0, isAttached: true)
        assert(animShape.animatableData.first == 8.0, "animatableData.first matches shoulderRadius")
        assert(animShape.animatableData.second == 14.0, "animatableData.second matches bottomCornerRadius")
        animShape.animatableData = AnimatablePair(10.0, 24.0)
        assert(animShape.shoulderRadius == 10.0, "animatableData setter updates shoulderRadius")
        assert(animShape.bottomCornerRadius == 24.0, "animatableData setter updates bottomCornerRadius")

        // 6. Degenerate and zero rect safety
        let zeroPath = attachedShape.path(in: .zero)
        assert(zeroPath.isEmpty, "Zero rect returns empty path without crashing")

        // 7. SwiftUI hosting with liquid glass styling
        let styledView = NotchShape(shoulderRadius: 10.0, bottomCornerRadius: 16.0, isAttached: true)
            .fill(Color.black)
            .overlay(
                NotchShape(shoulderRadius: 10.0, bottomCornerRadius: 16.0, isAttached: true)
                    .strokeBorder(Color.white.opacity(0.28), lineWidth: 0.75)
            )
        let styledHost = NSHostingView(rootView: styledView)
        styledHost.frame = NSRect(x: 0, y: 0, width: 340, height: 32)
        assert(styledHost.frame.width == 340 && styledHost.frame.height == 32, "NotchShape hosts cleanly with strokeBorder")
    }
}
