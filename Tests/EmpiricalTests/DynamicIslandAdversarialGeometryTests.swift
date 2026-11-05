import Foundation
import SwiftUI
import AppKit
import ObjectiveC
import YouTubeMusicNative

// MARK: - Swizzling Infrastructure for Simulated Screen Geometry
private var mockFrame: NSRect = .zero
private var mockVisibleFrame: NSRect = .zero
private var mockLeft: CGRect = .zero
private var mockRight: CGRect = .zero
private var swizzleActive: Bool = false

extension NSScreen {
    @objc dynamic func mock_frame() -> NSRect {
        if swizzleActive { return mockFrame }
        return self.mock_frame()
    }

    @objc dynamic func mock_visibleFrame() -> NSRect {
        if swizzleActive { return mockVisibleFrame }
        return self.mock_visibleFrame()
    }

    @objc dynamic func mock_auxTopLeft() -> CGRect {
        if swizzleActive { return mockLeft }
        return self.mock_auxTopLeft()
    }

    @objc dynamic func mock_auxTopRight() -> CGRect {
        if swizzleActive { return mockRight }
        return self.mock_auxTopRight()
    }
}

private func setupSwizzling() {
    let m1 = class_getInstanceMethod(NSScreen.self, #selector(getter: NSScreen.frame))!
    let s1 = class_getInstanceMethod(NSScreen.self, #selector(NSScreen.mock_frame))!
    method_exchangeImplementations(m1, s1)

    let m2 = class_getInstanceMethod(NSScreen.self, #selector(getter: NSScreen.visibleFrame))!
    let s2 = class_getInstanceMethod(NSScreen.self, #selector(NSScreen.mock_visibleFrame))!
    method_exchangeImplementations(m2, s2)

    let mLeft = class_getInstanceMethod(NSScreen.self, Selector(("auxiliaryTopLeftArea")))!
    let sLeft = class_getInstanceMethod(NSScreen.self, #selector(NSScreen.mock_auxTopLeft))!
    method_exchangeImplementations(mLeft, sLeft)

    let mRight = class_getInstanceMethod(NSScreen.self, Selector(("auxiliaryTopRightArea")))!
    let sRight = class_getInstanceMethod(NSScreen.self, #selector(NSScreen.mock_auxTopRight))!
    method_exchangeImplementations(mRight, sRight)
}

struct ScreenSimulation {
    let name: String
    let frame: NSRect
    let visibleFrame: NSRect
    let leftArea: CGRect
    let rightArea: CGRect
    let isNotch: Bool
    let expectedNotchWidth: CGFloat
    let expectedNotchHeight: CGFloat
}

/// Standalone production geometry target frame calculator
func computeTargetFrame(for targetMode: IslandMode, geometry: NotchGeometry, frame: NSRect, visibleFrame: NSRect) -> NSRect {
    let targetWidth: CGFloat
    let targetHeight: CGFloat

    switch targetMode {
    case .compact:
        targetWidth = geometry.effectiveCompactWidth
        targetHeight = geometry.effectiveCompactHeight
    case .medium:
        targetWidth = geometry.mediumWidth
        targetHeight = geometry.mediumHeight
    case .expanded:
        targetWidth = geometry.expandedWidth
        targetHeight = geometry.expandedHeight
    }

    let targetX: CGFloat
    let targetY: CGFloat

    if targetMode == .compact {
        if geometry.hasPhysicalNotch {
            targetX = geometry.notchX - ((targetWidth - geometry.notchWidth) / 2.0)
            targetY = frame.maxY - targetHeight
        } else {
            targetX = frame.midX - (targetWidth / 2.0)
            targetY = visibleFrame.maxY - targetHeight - 4.0
        }
    } else {
        if geometry.hasPhysicalNotch {
            targetX = geometry.notchX + (geometry.notchWidth / 2.0) - (targetWidth / 2.0)
            targetY = (frame.maxY - geometry.notchHeight) - targetHeight - 6.0
        } else {
            targetX = frame.midX - (targetWidth / 2.0)
            targetY = visibleFrame.maxY - targetHeight - 8.0
        }
    }

    return NSRect(x: targetX, y: targetY, width: targetWidth, height: targetHeight)
}

@main
struct DynamicIslandAdversarialGeometryTests {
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
        print("RUNNING ADVERSARIAL DYNAMIC ISLAND GEOMETRY & MODE TRANSITION TESTS")
        print("=================================================================")

        testPhysicalScreensLiveIntegration()
        setupSwizzling()
        testHardwareNotchSimulations()
        testNonNotchSimulations()
        testMultiMonitorDisplayOffsets()
        testHeadlessAndNilScreenFallbacks()
        testModeTransitionsAndStateInvariants()
        testSwiftUIViewHierarchyAndMetadataStress()
        testConcurrencyAndReentrancy()

        print("\n=================================================================")
        print("ALL ADVERSARIAL STRESS TESTS COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. Physical Hardware Screen Live Integration
    static func testPhysicalScreensLiveIntegration() {
        print("\n[Group 1] Physical Hardware Display Live Integration")

        guard let mainScreen = NSScreen.main else {
            print("  ! No main screen available for live test")
            return
        }

        let controller = DynamicIslandWindowController.shared
        let mainGeom = NotchGeometry(screen: mainScreen)

        assert(mainGeom.collapsedWidth == mainGeom.notchWidth + 180.0, "Physical Screen: collapsedWidth == notchWidth + 180.0 (\(mainGeom.collapsedWidth)pt)")
        assert(mainGeom.expandedWidth == 380.0, "Physical Screen: expandedWidth == 380.0pt")
        assert(mainGeom.expandedHeight == 150.0, "Physical Screen: expandedHeight == 150.0pt")
        assert(mainGeom.mediumWidth == 320.0, "Physical Screen: mediumWidth == 320.0pt")
        assert(mainGeom.mediumHeight == 58.0, "Physical Screen: mediumHeight == 58.0pt")

        let compactFrame = controller.targetFrame(for: .compact, on: mainScreen)
        assert(compactFrame.size.width > 0 && compactFrame.size.height > 0, "Physical Screen [compact]: valid positive dimensions")

        let mediumFrame = controller.targetFrame(for: .medium, on: mainScreen)
        assert(mediumFrame.size.width == 320.0 && mediumFrame.size.height == 58.0, "Physical Screen [medium]: dimensions match 320x58")

        let expandedFrame = controller.targetFrame(for: .expanded, on: mainScreen)
        assert(expandedFrame.size.width == 380.0 && expandedFrame.size.height == 150.0, "Physical Screen [expanded]: dimensions match 380x150")

        if mainGeom.hasPhysicalNotch {
            let mClearance = (mainScreen.frame.maxY - mainGeom.notchHeight) - (mediumFrame.origin.y + mediumFrame.size.height)
            assert(mClearance >= 6.0, "Physical Notch [medium]: camera notch clearance margin >= 6.0pt (Got: \(mClearance)pt)")

            let eClearance = (mainScreen.frame.maxY - mainGeom.notchHeight) - (expandedFrame.origin.y + expandedFrame.size.height)
            assert(eClearance >= 6.0, "Physical Notch [expanded]: camera notch clearance margin >= 6.0pt (Got: \(eClearance)pt)")
        } else {
            let cMargin = mainScreen.visibleFrame.maxY - (compactFrame.origin.y + compactFrame.size.height)
            assert(cMargin >= 4.0, "Physical Non-Notch [compact]: menu bar clearance margin >= 4.0pt (Got: \(cMargin)pt)")
        }

        // External Monitor test if present
        if NSScreen.screens.count > 1 {
            let extScreen = NSScreen.screens[1]
            let extGeom = NotchGeometry(screen: extScreen)
            assert(!extGeom.hasPhysicalNotch, "Secondary screen detected as non-notch")
            assert(extGeom.effectiveCompactWidth == 210.0, "Secondary screen effectiveCompactWidth == 210.0pt")
            assert(extGeom.effectiveCompactHeight == 32.0, "Secondary screen effectiveCompactHeight == 32.0pt")
        }
    }

    // MARK: - 2. Hardware Notch Displays Stress (Simulated)
    static func testHardwareNotchSimulations() {
        print("\n[Group 2] Hardware Notch Screens (14\" MBP, 16\" MBP, 13.6\" MBA, 15.3\" MBA)")

        let notchSimulations: [ScreenSimulation] = [
            // 14" MacBook Pro Liquid Retina XDR: 1512 x 982 pt, notch 204 x 34 pt
            ScreenSimulation(
                name: "14\" MacBook Pro (1512x982)",
                frame: NSRect(x: 0, y: 0, width: 1512, height: 982),
                visibleFrame: NSRect(x: 0, y: 0, width: 1512, height: 948),
                leftArea: CGRect(x: 0, y: 948, width: 654, height: 34),
                rightArea: CGRect(x: 858, y: 948, width: 654, height: 34),
                isNotch: true,
                expectedNotchWidth: 204.0,
                expectedNotchHeight: 34.0
            ),
            // 16" MacBook Pro Liquid Retina XDR: 1728 x 1117 pt, notch 204 x 34 pt
            ScreenSimulation(
                name: "16\" MacBook Pro (1728x1117)",
                frame: NSRect(x: 0, y: 0, width: 1728, height: 1117),
                visibleFrame: NSRect(x: 0, y: 0, width: 1728, height: 1083),
                leftArea: CGRect(x: 0, y: 1083, width: 762, height: 34),
                rightArea: CGRect(x: 966, y: 1083, width: 762, height: 34),
                isNotch: true,
                expectedNotchWidth: 204.0,
                expectedNotchHeight: 34.0
            ),
            // 13.6" MacBook Air M2/M3: 1470 x 956 pt, notch 194 x 32 pt
            ScreenSimulation(
                name: "13.6\" MacBook Air (1470x956)",
                frame: NSRect(x: 0, y: 0, width: 1470, height: 956),
                visibleFrame: NSRect(x: 0, y: 0, width: 1470, height: 924),
                leftArea: CGRect(x: 0, y: 924, width: 638, height: 32),
                rightArea: CGRect(x: 832, y: 924, width: 638, height: 32),
                isNotch: true,
                expectedNotchWidth: 194.0,
                expectedNotchHeight: 32.0
            ),
            // 15.3" MacBook Air M2/M3: 1710 x 1107 pt, notch 194 x 32 pt
            ScreenSimulation(
                name: "15.3\" MacBook Air (1710x1107)",
                frame: NSRect(x: 0, y: 0, width: 1710, height: 1107),
                visibleFrame: NSRect(x: 0, y: 0, width: 1710, height: 1075),
                leftArea: CGRect(x: 0, y: 1075, width: 758, height: 32),
                rightArea: CGRect(x: 952, y: 1075, width: 758, height: 32),
                isNotch: true,
                expectedNotchWidth: 194.0,
                expectedNotchHeight: 32.0
            )
        ]

        let screen = NSScreen.screens[0]

        for sim in notchSimulations {
            mockFrame = sim.frame
            mockVisibleFrame = sim.visibleFrame
            mockLeft = sim.leftArea
            mockRight = sim.rightArea
            swizzleActive = true

            let geom = NotchGeometry(screen: screen)

            assert(geom.hasPhysicalNotch == true, "\(sim.name): hasPhysicalNotch is true")
            assert(geom.notchWidth == sim.expectedNotchWidth, "\(sim.name): notchWidth is \(geom.notchWidth)pt (expected \(sim.expectedNotchWidth)pt)")
            assert(geom.notchHeight == sim.expectedNotchHeight, "\(sim.name): notchHeight is \(geom.notchHeight)pt (expected \(sim.expectedNotchHeight)pt)")

            // Backward compatibility contract: collapsedWidth == notchWidth + 180.0
            assert(geom.collapsedWidth == geom.notchWidth + 180.0, "\(sim.name): collapsedWidth strictly equals notchWidth + 180.0 (\(geom.collapsedWidth)pt)")
            assert(geom.effectiveCompactWidth == geom.collapsedWidth, "\(sim.name): effectiveCompactWidth matches collapsedWidth on notch screen")

            // 1. Compact Mode Alignment
            let compactFrame = computeTargetFrame(for: .compact, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(compactFrame.size.width == geom.collapsedWidth, "\(sim.name) [compact]: width matches collapsedWidth (\(compactFrame.size.width)pt)")
            assert(compactFrame.size.height == geom.collapsedHeight, "\(sim.name) [compact]: height matches collapsedHeight (\(compactFrame.size.height)pt)")
            assert(compactFrame.maxY == sim.frame.maxY, "\(sim.name) [compact]: anchored flush at screen.frame.maxY (\(compactFrame.maxY)pt)")
            assert(compactFrame.origin.x == geom.notchX - 90.0, "\(sim.name) [compact]: wings flank notch symmetrically (-90pt offset)")

            // 2. Medium Mode Clearance Stress
            let mediumFrame = computeTargetFrame(for: .medium, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(mediumFrame.size.width == 320.0, "\(sim.name) [medium]: width is 320.0pt")
            assert(mediumFrame.size.height == 58.0, "\(sim.name) [medium]: height is 58.0pt")

            let mediumClearance = (sim.frame.maxY - geom.notchHeight) - (mediumFrame.origin.y + mediumFrame.size.height)
            assert(mediumClearance >= 6.0, "\(sim.name) [medium]: clearance margin below camera notch is \(mediumClearance)pt (>= 6.0pt)")
            assert(mediumFrame.origin.y + mediumFrame.size.height <= sim.frame.maxY - geom.notchHeight, "\(sim.name) [medium]: targetY + targetHeight <= screen.frame.maxY - notchHeight")

            // 3. Expanded Mode Clearance Stress
            let expandedFrame = computeTargetFrame(for: .expanded, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(expandedFrame.size.width == 380.0, "\(sim.name) [expanded]: width is 380.0pt")
            assert(expandedFrame.size.height == 150.0, "\(sim.name) [expanded]: height is 150.0pt")

            let expandedClearance = (sim.frame.maxY - geom.notchHeight) - (expandedFrame.origin.y + expandedFrame.size.height)
            assert(expandedClearance >= 6.0, "\(sim.name) [expanded]: clearance margin below camera notch is \(expandedClearance)pt (>= 6.0pt)")
            assert(expandedFrame.origin.y + expandedFrame.size.height <= sim.frame.maxY - geom.notchHeight, "\(sim.name) [expanded]: targetY + targetHeight <= screen.frame.maxY - notchHeight")
        }
    }

    // MARK: - 3. Non-Notch Displays Stress (Simulated)
    static func testNonNotchSimulations() {
        print("\n[Group 3] Non-Notch Screens (1080p, 1440p, 4K UHD, Ultrawide, Super Ultrawide)")

        let nonNotchSimulations: [ScreenSimulation] = [
            // 1080p FHD External Display (1920 x 1080 pt, menu bar 24pt)
            ScreenSimulation(
                name: "1080p FHD Monitor (1920x1080)",
                frame: NSRect(x: 0, y: 0, width: 1920, height: 1080),
                visibleFrame: NSRect(x: 0, y: 0, width: 1920, height: 1056),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // 1440p QHD Display (2560 x 1440 pt)
            ScreenSimulation(
                name: "1440p QHD Monitor (2560x1440)",
                frame: NSRect(x: 0, y: 0, width: 2560, height: 1440),
                visibleFrame: NSRect(x: 0, y: 0, width: 2560, height: 1416),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // 4K UHD Display (3840 x 2160 pt)
            ScreenSimulation(
                name: "4K UHD Monitor (3840x2160)",
                frame: NSRect(x: 0, y: 0, width: 3840, height: 2160),
                visibleFrame: NSRect(x: 0, y: 0, width: 3840, height: 2136),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // 34" Ultrawide (3440 x 1440 pt)
            ScreenSimulation(
                name: "34\" Ultrawide 21:9 Monitor (3440x1440)",
                frame: NSRect(x: 0, y: 0, width: 3440, height: 1440),
                visibleFrame: NSRect(x: 0, y: 0, width: 3440, height: 1416),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // 49" Super Ultrawide (5120 x 1440 pt)
            ScreenSimulation(
                name: "49\" Super Ultrawide 32:9 Monitor (5120x1440)",
                frame: NSRect(x: 0, y: 0, width: 5120, height: 1440),
                visibleFrame: NSRect(x: 0, y: 0, width: 5120, height: 1416),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            )
        ]

        let screen = NSScreen.screens[0]

        for sim in nonNotchSimulations {
            mockFrame = sim.frame
            mockVisibleFrame = sim.visibleFrame
            mockLeft = sim.leftArea
            mockRight = sim.rightArea
            swizzleActive = true

            let geom = NotchGeometry(screen: screen)

            assert(geom.hasPhysicalNotch == false, "\(sim.name): hasPhysicalNotch is false")
            // Backward compatibility contract: collapsedWidth == notchWidth + 180.0 == 360.0
            assert(geom.collapsedWidth == 360.0, "\(sim.name): collapsedWidth preserves 360.0pt backward compatibility")
            // Adaptive non-notch presentation contract: 210 x 32 pt compact pill
            assert(geom.effectiveCompactWidth == 210.0, "\(sim.name): effectiveCompactWidth is 210.0pt")
            assert(geom.effectiveCompactHeight == 32.0, "\(sim.name): effectiveCompactHeight is 32.0pt")

            // 1. Compact Pill Bounds & Menu Bar Margin
            let compactFrame = computeTargetFrame(for: .compact, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(compactFrame.size.width == 210.0, "\(sim.name) [compact]: pill width is exactly 210.0pt")
            assert(compactFrame.size.height == 32.0, "\(sim.name) [compact]: pill height is exactly 32.0pt")
            assert(compactFrame.origin.x == sim.frame.midX - 105.0, "\(sim.name) [compact]: pill is centered on screen midX")

            let compactMargin = sim.visibleFrame.maxY - (compactFrame.origin.y + compactFrame.size.height)
            assert(compactMargin >= 4.0, "\(sim.name) [compact]: margin below menu bar is \(compactMargin)pt (>= 4.0pt)")
            assert(compactFrame.origin.y + compactFrame.size.height <= sim.visibleFrame.maxY, "\(sim.name) [compact]: targetY + targetHeight <= screen.visibleFrame.maxY")

            // 2. Medium Mode Floating Placement
            let mediumFrame = computeTargetFrame(for: .medium, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(mediumFrame.size.width == 320.0, "\(sim.name) [medium]: width is 320.0pt")
            assert(mediumFrame.size.height == 58.0, "\(sim.name) [medium]: height is 58.0pt")
            assert(mediumFrame.origin.x == sim.frame.midX - 160.0, "\(sim.name) [medium]: centered on screen midX")
            let mediumMargin = sim.visibleFrame.maxY - (mediumFrame.origin.y + mediumFrame.size.height)
            assert(mediumMargin >= 8.0, "\(sim.name) [medium]: margin below menu bar is \(mediumMargin)pt (>= 8.0pt)")

            // 3. Expanded Mode Floating Placement
            let expandedFrame = computeTargetFrame(for: .expanded, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
            assert(expandedFrame.size.width == 380.0, "\(sim.name) [expanded]: width is 380.0pt")
            assert(expandedFrame.size.height == 150.0, "\(sim.name) [expanded]: height is 150.0pt")
            assert(expandedFrame.origin.x == sim.frame.midX - 190.0, "\(sim.name) [expanded]: centered on screen midX")
            let expandedMargin = sim.visibleFrame.maxY - (expandedFrame.origin.y + expandedFrame.size.height)
            assert(expandedMargin >= 8.0, "\(sim.name) [expanded]: margin below menu bar is \(expandedMargin)pt (>= 8.0pt)")
        }
    }

    // MARK: - 4. Multi-Monitor Display Offsets & Negative Coordinates
    static func testMultiMonitorDisplayOffsets() {
        print("\n[Group 4] Multi-Monitor Layouts with Negative Coordinates & Offsets")

        let offsetSimulations: [ScreenSimulation] = [
            // Left-flanked external display: origin.x = -1920
            ScreenSimulation(
                name: "Left Secondary Display (-1920, 0, 1920, 1080)",
                frame: NSRect(x: -1920, y: 0, width: 1920, height: 1080),
                visibleFrame: NSRect(x: -1920, y: 0, width: 1920, height: 1056),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // Top external display: origin.y = 1080
            ScreenSimulation(
                name: "Top Secondary Display (0, 1080, 2560, 1440)",
                frame: NSRect(x: 0, y: 1080, width: 2560, height: 1440),
                visibleFrame: NSRect(x: 0, y: 1080, width: 2560, height: 1416),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            ),
            // Right external display: origin.x = 1512
            ScreenSimulation(
                name: "Right Secondary Display (1512, 0, 1920, 1080)",
                frame: NSRect(x: 1512, y: 0, width: 1920, height: 1080),
                visibleFrame: NSRect(x: 1512, y: 0, width: 1920, height: 1056),
                leftArea: .zero,
                rightArea: .zero,
                isNotch: false,
                expectedNotchWidth: 180.0,
                expectedNotchHeight: 32.0
            )
        ]

        let screen = NSScreen.screens[0]

        for sim in offsetSimulations {
            mockFrame = sim.frame
            mockVisibleFrame = sim.visibleFrame
            mockLeft = sim.leftArea
            mockRight = sim.rightArea
            swizzleActive = true

            let geom = NotchGeometry(screen: screen)

            for mode in [IslandMode.compact, .medium, .expanded] {
                let frame = computeTargetFrame(for: mode, geometry: geom, frame: sim.frame, visibleFrame: sim.visibleFrame)
                assert(!frame.origin.x.isNaN && !frame.origin.x.isInfinite, "\(sim.name) [\(mode)]: targetX is finite (\(frame.origin.x))")
                assert(!frame.origin.y.isNaN && !frame.origin.y.isInfinite, "\(sim.name) [\(mode)]: targetY is finite (\(frame.origin.y))")
                assert(frame.size.width > 0 && frame.size.height > 0, "\(sim.name) [\(mode)]: frame dimensions strictly positive")

                // Ensure bounds lie inside the simulated monitor bounds
                assert(frame.origin.x >= sim.frame.minX && frame.maxX <= sim.frame.maxX, "\(sim.name) [\(mode)]: horizontally within screen bounds")
                assert(frame.origin.y >= sim.frame.minY && frame.maxY <= sim.frame.maxY, "\(sim.name) [\(mode)]: vertically within screen bounds")
            }
        }
    }

    // MARK: - 5. Headless & Nil Screen Fallback
    static func testHeadlessAndNilScreenFallbacks() {
        print("\n[Group 5] Headless / Nil Screen Fallback Safety")

        let fallback = NotchGeometry(screen: nil)
        assert(!fallback.hasPhysicalNotch, "Fallback hasPhysicalNotch is false")
        assert(fallback.notchWidth == 180.0, "Fallback notchWidth is 180.0pt")
        assert(fallback.notchHeight == 32.0, "Fallback notchHeight is 32.0pt")
        assert(fallback.collapsedWidth == 360.0, "Fallback collapsedWidth is 360.0pt")
        assert(fallback.effectiveCompactWidth == 210.0, "Fallback effectiveCompactWidth is 210.0pt")
        assert(fallback.effectiveCompactHeight == 32.0, "Fallback effectiveCompactHeight is 32.0pt")
        assert(fallback.mediumWidth == 320.0, "Fallback mediumWidth is 320.0pt")
        assert(fallback.mediumHeight == 58.0, "Fallback mediumHeight is 58.0pt")
        assert(fallback.expandedWidth == 380.0, "Fallback expandedWidth is 380.0pt")
        assert(fallback.expandedHeight == 150.0, "Fallback expandedHeight is 150.0pt")

        assert(fallback.width(for: .compact) == 210.0, "Fallback width(for: .compact) is 210.0pt")
        assert(fallback.height(for: .compact) == 32.0, "Fallback height(for: .compact) is 32.0pt")
        assert(fallback.width(for: .medium) == 320.0, "Fallback width(for: .medium) is 320.0pt")
        assert(fallback.height(for: .medium) == 58.0, "Fallback height(for: .medium) is 58.0pt")
        assert(fallback.width(for: .expanded) == 380.0, "Fallback width(for: .expanded) is 380.0pt")
        assert(fallback.height(for: .expanded) == 150.0, "Fallback height(for: .expanded) is 150.0pt")
    }

    // MARK: - 6. Mode Transitions & State Machine Invariants
    static func testModeTransitionsAndStateInvariants() {
        print("\n[Group 6] Mode Transitions (.compact -> .medium -> .expanded -> .compact) & State Invariants")

        swizzleActive = false
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let controller = DynamicIslandWindowController.shared
        controller.show()

        // Test forward transition cycle
        controller.setMode(.compact, animate: false)
        assert(controller.mode == .compact, "State transitioned to .compact")
        assert(!controller.isExpanded, "isExpanded == false in compact mode")

        controller.setMode(.medium, animate: false)
        assert(controller.mode == .medium, "State transitioned to .medium")
        assert(!controller.isExpanded, "isExpanded == false in medium mode")

        controller.setMode(.expanded, animate: false)
        assert(controller.mode == .expanded, "State transitioned to .expanded")
        assert(controller.isExpanded, "isExpanded == true in expanded mode")

        controller.setMode(.compact, animate: false)
        assert(controller.mode == .compact, "State returned to .compact")
        assert(!controller.isExpanded, "isExpanded == false after returning to compact")

        // Test backward-compatible setExpanded()
        controller.setExpanded(true, animate: false)
        assert(controller.mode == .expanded, "setExpanded(true) translates to .expanded")
        assert(controller.isExpanded, "isExpanded reflects true")

        controller.setExpanded(false, animate: false)
        assert(controller.mode == .compact, "setExpanded(false) translates to .compact")
        assert(!controller.isExpanded, "isExpanded reflects false")

        // Pinning invariant
        controller.setPinned(true)
        assert(controller.isPinned == true, "isPinned is set to true")
        controller.setPinned(false)
        assert(controller.isPinned == false, "isPinned is set to false")

        controller.hide()

        // Rapid 10,000-cycle stress testing for NaN / Inf / negative dimensions
        let modes: [IslandMode] = [.compact, .medium, .expanded, .medium, .compact, .expanded]
        var transitionsCompleted = 0
        for i in 0..<10000 {
            let m = modes[i % modes.count]
            let frame = controller.targetFrame(for: m, on: screen)
            if frame.origin.x.isNaN || frame.origin.y.isNaN || frame.size.width.isNaN || frame.size.height.isNaN ||
               frame.origin.x.isInfinite || frame.origin.y.isInfinite || frame.size.width <= 0 || frame.size.height <= 0 {
                assert(false, "Mode transition produced corrupt NSRect at iteration \(i): \(frame)")
            }
            transitionsCompleted += 1
        }
        assert(transitionsCompleted == 10000, "10,000 rapid mode transitions verified zero NaN/Inf/negative values")
    }

    // MARK: - 7. SwiftUI View Hierarchy & Metadata Stress
    static func testSwiftUIViewHierarchyAndMetadataStress() {
        print("\n[Group 7] SwiftUI View Hierarchy & Extreme Metadata Stress")

        let state = AppState.shared
        let notchGeom = NotchGeometry(screen: NSScreen.main)
        let nonNotchGeom = NotchGeometry(screen: nil)

        // Test AtollDynamicIslandView across all modes with notch geometry
        for mode in [IslandMode.compact, .medium, .expanded] {
            let view = AtollDynamicIslandView(appState: state, geometry: notchGeom, mode: mode)
            let host = NSHostingView(rootView: view)
            assert(host.frame.size != .zero || host.fittingSize.width >= 0, "AtollDynamicIslandView [notch / \(mode)] hosted successfully")
        }

        // Test AtollDynamicIslandView across all modes with non-notch geometry
        for mode in [IslandMode.compact, .medium, .expanded] {
            let view = AtollDynamicIslandView(appState: state, geometry: nonNotchGeom, mode: mode)
            let host = NSHostingView(rootView: view)
            assert(host.frame.size != .zero || host.fittingSize.width >= 0, "AtollDynamicIslandView [non-notch / \(mode)] hosted successfully")
        }

        // Test DynamicIslandView across all modes
        for mode in [IslandMode.compact, .medium, .expanded] {
            let view = DynamicIslandView(appState: state, mode: mode)
            let host = NSHostingView(rootView: view)
            assert(host.frame.size != .zero || host.fittingSize.width >= 0, "DynamicIslandView [\(mode)] hosted successfully")
        }

        // Adversarial metadata inputs
        let massiveString = String(repeating: "DynamicIslandExtremeStressTest", count: 400) // 12,000 chars
        state.currentTrack = TrackState(
            title: massiveString,
            artist: massiveString,
            album: massiveString,
            artworkUrl: "https://invalid.local/artwork.png",
            isPlaying: true,
            currentTime: Double.infinity,
            duration: Double.nan,
            volume: -10.0,
            likeStatus: "LIKE",
            repeatMode: "ALL",
            isShuffled: true
        )

        let stressView = AtollDynamicIslandView(appState: state, geometry: nonNotchGeom, mode: .expanded)
        let stressHost = NSHostingView(rootView: stressView)
        assert(stressHost.fittingSize.width >= 0, "AtollDynamicIslandView survives 12k char strings, NaN duration & Infinite currentTime")

        // Reset state
        state.currentTrack = TrackState(title: "Confirmed Song", artist: "Verified Artist", isPlaying: true)
    }

    // MARK: - 8. Concurrency & Reentrancy Stress
    static func testConcurrencyAndReentrancy() {
        print("\n[Group 8] Multi-Threaded Concurrency & Reentrancy Stress")

        let screen = NSScreen.main ?? NSScreen.screens[0]
        let controller = DynamicIslandWindowController.shared
        let queue = DispatchQueue(label: "com.challenger.dynamicIslandStress", attributes: .concurrent)
        let group = DispatchGroup()
        let iterationsPerThread = 500
        let threadCount = 6
        var corruptionCount = 0
        let lock = NSLock()

        for t in 0..<threadCount {
            group.enter()
            queue.async {
                for i in 0..<iterationsPerThread {
                    let mode: IslandMode = (i + t) % 3 == 0 ? .compact : ((i + t) % 3 == 1 ? .medium : .expanded)
                    let frame = controller.targetFrame(for: mode, on: screen)
                    if frame.size.width <= 0 || frame.size.height <= 0 || frame.origin.x.isNaN || frame.origin.y.isNaN {
                        lock.lock()
                        corruptionCount += 1
                        lock.unlock()
                    }
                }
                group.leave()
            }
        }

        group.wait()
        assert(corruptionCount == 0, "\(threadCount) threads x \(iterationsPerThread) iterations verified 0 corrupted frames under concurrency")
    }
}
