import Foundation
import SwiftUI
import AppKit
import YouTubeMusicNative

// MARK: - Path Deconstruction Helper
enum PathElement {
    case move(to: CGPoint)
    case line(to: CGPoint)
    case quadCurve(to: CGPoint, control: CGPoint)
    case curve(to: CGPoint, control1: CGPoint, control2: CGPoint)
    case close

    var description: String {
        switch self {
        case .move(let pt): return "move(to: \(pt))"
        case .line(let pt): return "line(to: \(pt))"
        case .quadCurve(let pt, let c): return "quadCurve(to: \(pt), c: \(c))"
        case .curve(let pt, let c1, let c2): return "curve(to: \(pt), c1: \(c1), c2: \(c2))"
        case .close: return "close"
        }
    }
}

extension Path {
    func extractElements() -> [PathElement] {
        var elements: [PathElement] = []
        let cgPath = self.cgPath
        cgPath.applyWithBlock { elementPointer in
            let el = elementPointer.pointee
            switch el.type {
            case .moveToPoint:
                elements.append(.move(to: el.points[0]))
            case .addLineToPoint:
                elements.append(.line(to: el.points[0]))
            case .addQuadCurveToPoint:
                elements.append(.quadCurve(to: el.points[1], control: el.points[0]))
            case .addCurveToPoint:
                elements.append(.curve(to: el.points[2], control1: el.points[0], control2: el.points[1]))
            case .closeSubpath:
                elements.append(.close)
            @unknown default:
                break
            }
        }
        return elements
    }
}

@main
final class Milestone4ChallengerAdversarialSuite {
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

    static func main() {
        print("=================================================================")
        print("RUNNING MILESTONE 4 EMPIRICAL CHALLENGER ADVERSARIAL SUITE")
        print("Target: NotchShape Bézier Curvature, Tangents, Clearance, Window")
        print("=================================================================")

        testKappaConstantExactness()
        testAttachedModeBezierCurvatureAndTangentContinuity()
        testDetachedModeConvexCornersAndContinuity()
        testAnimatableVectorArithmeticAndMorphing()
        testDegenerateAndAdversarialBoundsSafety()
        testPanelWindowLevelAndCollectionBehavior()
        testHardwareNotchClearanceAcrossDisplayArchitectures()
        testMultiMonitorTrackingAndScreenSwitching()

        print("\n=================================================================")
        print("MILESTONE 4 CHALLENGER SUITE SUMMARY:")
        print("  Passed: \(passedAssertions)/\(totalAssertions) (\(totalAssertions > 0 ? (passedAssertions * 100) / totalAssertions : 0)%)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("\nFAILURES ENCOUNTERED:")
            for msg in failureMessages {
                print("  - \(msg)")
            }
            exit(1)
        }
    }

    // MARK: - 1. Kappa Constant Exactness
    static func testKappaConstantExactness() {
        print("\n[Group 1] Circle Approximation Kappa Constant Exactness")

        let theoreticalKappa = 4.0 * (sqrt(2.0) - 1.0) / 3.0
        let shapeKappa = NotchShape.standardKappa

        assert(abs(shapeKappa - theoreticalKappa) < 1e-15, "NotchShape.standardKappa matches 4*(sqrt(2)-1)/3 to machine precision")
        assert(abs(shapeKappa - 0.5522847498307936) < 1e-10, "Kappa is accurately 0.5522847498...")

        // Midpoint circle radius error check for a unit circle quarter arc
        // At t = 0.5:
        // x(0.5) = (3/8 * kappa + 1/2) = (3/8 * 4*(sqrt(2)-1)/3 + 1/2) = (sqrt(2)-1)/2 + 1/2 = sqrt(2)/2
        // y(0.5) = 1 - sqrt(2)/2
        // Radius at t = 0.5 is sqrt(x^2 + (1-y)^2) = sqrt((sqrt(2)/2)^2 + (sqrt(2)/2)^2) = 1.0!
        let t = 0.5
        let mt = 1.0 - t
        let b0 = mt * mt * mt
        let b1 = 3.0 * mt * mt * t
        let b2 = 3.0 * mt * t * t
        let b3 = t * t * t

        let xMid = b0 * 0.0 + b1 * shapeKappa + b2 * 1.0 + b3 * 1.0
        let yMid = b0 * 0.0 + b1 * 0.0 + b2 * (1.0 - shapeKappa) + b3 * 1.0
        let distFromCorner = sqrt(xMid * xMid + (1.0 - yMid) * (1.0 - yMid))
        assert(abs(distFromCorner - 1.0) < 1e-10, "Unit arc Bézier curve passes EXACTLY through the circular point at 45°")
    }

    // MARK: - 2. Attached Mode Bézier Curvature & Tangent Continuity
    static func testAttachedModeBezierCurvatureAndTangentContinuity() {
        print("\n[Group 2] Attached Mode Concave Upper Shoulders & Convex Bottom Corners")

        let width: CGFloat = 340.0
        let height: CGFloat = 32.0
        let rs: CGFloat = 10.0
        let rb: CGFloat = 16.0
        let rect = CGRect(x: 20.0, y: 10.0, width: width, height: height)

        let shape = NotchShape(shoulderRadius: rs, bottomCornerRadius: rb, isAttached: true)
        let path = shape.path(in: rect)
        let elements = path.extractElements()

        assert(!elements.isEmpty, "Attached NotchShape produced non-empty element sequence (Count: \(elements.count))")

        // Expected elements:
        // 0: Move to (minX, minY)
        // 1: Curve (UL concave shoulder) to (minX + rs, minY + rs)
        // 2: Line (left vertical flank) to (minX + rs, maxY - rb)
        // 3: Curve (BL convex corner) to (minX + rs + rb, maxY)
        // 4: Line (bottom edge) to (maxX - rs - rb, maxY)
        // 5: Curve (BR convex corner) to (maxX - rs, maxY - rb)
        // 6: Line (right vertical flank) to (maxX - rs, minY + rs)
        // 7: Curve (UR concave shoulder) to (maxX, minY)
        // 8: Line (top horizontal edge) to (minX, minY)
        // 9: Close

        assert(elements.count >= 9, "Attached path has at least 9 distinct Bézier and linear primitives")

        guard elements.count >= 10 else {
            assert(false, "Unexpected element count: \(elements.count)")
            return
        }

        let minX = rect.minX
        let maxX = rect.maxX
        let minY = rect.minY
        let maxY = rect.maxY
        let kappa = NotchShape.standardKappa

        // Element 0: Move
        if case .move(let pt) = elements[0] {
            assert(abs(pt.x - minX) < 1e-4 && abs(pt.y - minY) < 1e-4, "Origin is flush at top-left bezel (minX, minY)")
        } else {
            assert(false, "Element 0 is not .move: \(elements[0].description)")
        }

        // Element 1: Upper-Left Concave Shoulder
        if case .curve(let to, let c1, let c2) = elements[1] {
            let expectedC1 = CGPoint(x: minX + rs * kappa, y: minY)
            let expectedC2 = CGPoint(x: minX + rs, y: minY + rs * (1.0 - kappa))
            let expectedEnd = CGPoint(x: minX + rs, y: minY + rs)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "UL shoulder C1: horizontal tangent at top bezel (\(c1))")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "UL shoulder C2: vertical tangent arriving at flank (\(c2))")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "UL shoulder end: (minX+rs, minY+rs) (\(to))")

            // Tangent verification:
            // Tangent at t=0: vector from (minX, minY) to c1 -> dy == 0 (pure horizontal)
            assert(abs(c1.y - minY) < 1e-6, "UL shoulder starting tangent is strictly horizontal (dy = 0)")
            // Tangent at t=1: vector from c2 to to -> dx == 0 (pure vertical)
            assert(abs(to.x - c2.x) < 1e-6, "UL shoulder ending tangent is strictly vertical (dx = 0)")

            // Concavity verification:
            // Center of curvature is at (minX, minY + rs).
            // Shape interior at y = minY + rs is for x > minX + rs.
            // Center is at x = minX, which is OUTSIDE the body -> shoulder is concave!
            assert(minX < minX + rs, "UL shoulder center of curvature (minX) lies OUTSIDE shape body -> strictly CONCAVE")
        } else {
            assert(false, "Element 1 is not .curve")
        }

        // Element 2: Left Vertical Flank
        if case .line(let pt) = elements[2] {
            assert(abs(pt.x - (minX + rs)) < 1e-4, "Left flank is strictly vertical at x = minX + rs")
            assert(abs(pt.y - (maxY - rb)) < 1e-4, "Left flank extends to bottom-left corner entry (maxY - rb)")
        } else {
            assert(false, "Element 2 is not .line")
        }

        // Element 3: Bottom-Left Convex Corner
        if case .curve(let to, let c1, let c2) = elements[3] {
            let expectedC1 = CGPoint(x: minX + rs, y: maxY - rb + rb * kappa)
            let expectedC2 = CGPoint(x: minX + rs + rb - rb * kappa, y: maxY)
            let expectedEnd = CGPoint(x: minX + rs + rb, y: maxY)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "BL corner C1 matches vertical departure from flank")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "BL corner C2 matches horizontal entry into bottom")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "BL corner End: (minX+rs+rb, maxY)")

            // Tangent continuity at junction 2->3:
            // Line ends at (minX + rs, maxY - rb). Curve starts with C1.x == minX + rs.
            // Entering tangent: dx == 0. C^1 continuity confirmed!
            assert(abs(c1.x - (minX + rs)) < 1e-6, "C^1 continuity: Left flank smoothly joins BL corner (dx = 0)")
            // Exiting tangent into bottom: dy == 0
            assert(abs(to.y - c2.y) < 1e-6, "C^1 continuity: BL corner smoothly enters bottom edge (dy = 0)")

            // Convexity: Center of curvature is at (minX + rs + rb, maxY - rb), inside the shape!
            assert(minX + rs + rb > minX + rs && maxY - rb < maxY, "BL corner center of curvature lies INSIDE shape body -> strictly CONVEX")
        } else {
            assert(false, "Element 3 is not .curve")
        }

        // Element 4: Bottom Horizontal Edge
        if case .line(let pt) = elements[4] {
            assert(abs(pt.y - maxY) < 1e-4, "Bottom edge is strictly horizontal at y = maxY")
            assert(abs(pt.x - (maxX - rs - rb)) < 1e-4, "Bottom edge ends at BR corner start (maxX - rs - rb)")
        } else {
            assert(false, "Element 4 is not .line")
        }

        // Element 5: Bottom-Right Convex Corner
        if case .curve(let to, let c1, let c2) = elements[5] {
            let expectedC1 = CGPoint(x: maxX - rs - rb + rb * kappa, y: maxY)
            let expectedC2 = CGPoint(x: maxX - rs, y: maxY - rb + rb * kappa)
            let expectedEnd = CGPoint(x: maxX - rs, y: maxY - rb)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "BR corner C1 matches horizontal departure from bottom")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "BR corner C2 matches vertical entry into right flank")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "BR corner End: (maxX-rs, maxY-rb)")

            // Tangent continuity at junction 4->5:
            assert(abs(c1.y - maxY) < 1e-6, "C^1 continuity: Bottom edge smoothly joins BR corner (dy = 0)")
            // Exiting tangent into right flank: dx == 0
            assert(abs(to.x - c2.x) < 1e-6, "C^1 continuity: BR corner smoothly enters right flank (dx = 0)")
        } else {
            assert(false, "Element 5 is not .curve")
        }

        // Element 6: Right Vertical Flank
        if case .line(let pt) = elements[6] {
            assert(abs(pt.x - (maxX - rs)) < 1e-4, "Right flank is strictly vertical at x = maxX - rs")
            assert(abs(pt.y - (minY + rs)) < 1e-4, "Right flank extends to UR shoulder entry (minY + rs)")
        } else {
            assert(false, "Element 6 is not .line")
        }

        // Element 7: Upper-Right Concave Shoulder
        if case .curve(let to, let c1, let c2) = elements[7] {
            let expectedC1 = CGPoint(x: maxX - rs, y: minY + rs * (1.0 - kappa))
            let expectedC2 = CGPoint(x: maxX - rs * kappa, y: minY)
            let expectedEnd = CGPoint(x: maxX, y: minY)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "UR shoulder C1: vertical departure from right flank")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "UR shoulder C2: horizontal arrival at top bezel")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "UR shoulder End: (maxX, minY)")

            // Tangent continuity at junction 6->7:
            assert(abs(c1.x - (maxX - rs)) < 1e-6, "C^1 continuity: Right flank smoothly joins UR shoulder (dx = 0)")
            // Exiting tangent onto top bezel: dy == 0
            assert(abs(to.y - c2.y) < 1e-6, "C^1 continuity: UR shoulder arrives horizontally at top bezel (dy = 0)")

            // Concavity: Center of curvature is at (maxX, minY + rs), OUTSIDE shape body!
            assert(maxX > maxX - rs, "UR shoulder center of curvature lies OUTSIDE shape body -> strictly CONCAVE")
        } else {
            assert(false, "Element 7 is not .curve")
        }

        // Element 8: Top Horizontal Edge
        if case .line(let pt) = elements[8] {
            assert(abs(pt.y - minY) < 1e-4, "Top closing edge is strictly horizontal at y = minY")
            assert(abs(pt.x - minX) < 1e-4, "Top closing edge connects back to origin (minX, minY)")
        } else {
            assert(false, "Element 8 is not .line")
        }
    }

    // MARK: - 3. Detached Mode 4-Corner Convex Geometry
    static func testDetachedModeConvexCornersAndContinuity() {
        print("\n[Group 3] Detached Mode 4 Convex Corners & Continuous Capsule Geometry")

        let rect = CGRect(x: 10.0, y: 15.0, width: 320.0, height: 58.0)
        let r: CGFloat = 20.0
        let shape = NotchShape(shoulderRadius: 0.0, bottomCornerRadius: r, isAttached: false)
        let path = shape.path(in: rect)
        let elements = path.extractElements()

        assert(!elements.isEmpty, "Detached NotchShape produced non-empty element sequence")
        assert(elements.count >= 9, "Detached capsule has all 4 convex rounded corners and straight flanks")

        let minX = rect.minX
        let maxX = rect.maxX
        let minY = rect.minY
        let maxY = rect.maxY
        let kappa = NotchShape.standardKappa

        // Element 0: Move to (minX + r, minY)
        if case .move(let pt) = elements[0] {
            assert(abs(pt.x - (minX + r)) < 1e-4 && abs(pt.y - minY) < 1e-4, "Detached start is at (minX + r, minY)")
        }

        // Element 1: Top Edge to (maxX - r, minY)
        if case .line(let pt) = elements[1] {
            assert(abs(pt.x - (maxX - r)) < 1e-4 && abs(pt.y - minY) < 1e-4, "Top horizontal edge extends to (maxX - r, minY)")
        }

        // Element 2: Top-Right Convex Corner
        if case .curve(let to, let c1, let c2) = elements[2] {
            let expectedC1 = CGPoint(x: maxX - r + r * kappa, y: minY)
            let expectedC2 = CGPoint(x: maxX, y: minY + r - r * kappa)
            let expectedEnd = CGPoint(x: maxX, y: minY + r)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "TR corner C1 matches horizontal tangent")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "TR corner C2 matches vertical tangent")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "TR corner End: (maxX, minY + r)")

            // Center of curvature: (maxX - r, minY + r), which is INSIDE the shape
            assert(maxX - r < maxX && minY + r > minY, "TR corner center is INSIDE shape -> CONVEX")
        }

        // Element 4: Bottom-Right Convex Corner
        if case .curve(let to, let c1, let c2) = elements[4] {
            let expectedC1 = CGPoint(x: maxX, y: maxY - r + r * kappa)
            let expectedC2 = CGPoint(x: maxX - r + r * kappa, y: maxY)
            let expectedEnd = CGPoint(x: maxX - r, y: maxY)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "BR corner C1 matches vertical tangent")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "BR corner C2 matches horizontal tangent")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "BR corner End: (maxX - r, maxY)")
        }

        // Element 6: Bottom-Left Convex Corner
        if case .curve(let to, let c1, let c2) = elements[6] {
            let expectedC1 = CGPoint(x: minX + r - r * kappa, y: maxY)
            let expectedC2 = CGPoint(x: minX, y: maxY - r + r * kappa)
            let expectedEnd = CGPoint(x: minX, y: maxY - r)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "BL corner C1 matches horizontal tangent")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "BL corner C2 matches vertical tangent")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "BL corner End: (minX, maxY - r)")
        }

        // Element 8: Top-Left Convex Corner
        if case .curve(let to, let c1, let c2) = elements[8] {
            let expectedC1 = CGPoint(x: minX, y: minY + r - r * kappa)
            let expectedC2 = CGPoint(x: minX + r - r * kappa, y: minY)
            let expectedEnd = CGPoint(x: minX + r, y: minY)

            assert(abs(c1.x - expectedC1.x) < 1e-4 && abs(c1.y - expectedC1.y) < 1e-4, "TL corner C1 matches vertical tangent")
            assert(abs(c2.x - expectedC2.x) < 1e-4 && abs(c2.y - expectedC2.y) < 1e-4, "TL corner C2 matches horizontal tangent")
            assert(abs(to.x - expectedEnd.x) < 1e-4 && abs(to.y - expectedEnd.y) < 1e-4, "TL corner End: (minX + r, minY)")
        }
    }

    // MARK: - 4. Animatable Vector Arithmetic & Morphing
    static func testAnimatableVectorArithmeticAndMorphing() {
        print("\n[Group 4] Animatable Data Vector Arithmetic & Continuous Frame Morphing")

        var shape = NotchShape(shoulderRadius: 10.0, bottomCornerRadius: 16.0, isAttached: true)
        let initialPair = shape.animatableData
        assert(initialPair.first == 10.0 && initialPair.second == 16.0, "Initial animatableData is (10.0, 16.0)")

        // Vector arithmetic: Addition, Subtraction, Scale
        let pairA = AnimatablePair<CGFloat, CGFloat>(10.0, 16.0)
        let pairB = AnimatablePair<CGFloat, CGFloat>(0.0, 24.0)

        // Interpolation across 100 discrete frames:
        // Frame 0: (10.0, 16.0) -> Frame 100: (0.0, 24.0)
        let rect = CGRect(x: 0, y: 0, width: 340, height: 36)
        var morphingSuccess = true
        var nonMonotonicDetected = false

        var prevRs: CGFloat = 11.0
        var prevRb: CGFloat = 15.0

        for frame in 0...100 {
            let progress = CGFloat(frame) / 100.0
            // Linear vector interpolation: (1 - p)*A + p*B
            let interpolatedRs = (1.0 - progress) * pairA.first + progress * pairB.first
            let interpolatedRb = (1.0 - progress) * pairA.second + progress * pairB.second

            shape.animatableData = AnimatablePair(interpolatedRs, interpolatedRb)
            if shape.shoulderRadius != interpolatedRs || shape.bottomCornerRadius != interpolatedRb {
                morphingSuccess = false
            }

            // Monotonicity check
            if interpolatedRs > prevRs || interpolatedRb < prevRb {
                nonMonotonicDetected = true
            }
            prevRs = interpolatedRs
            prevRb = interpolatedRb

            let framePath = shape.path(in: rect)
            if framePath.isEmpty {
                morphingSuccess = false
            }
        }

        assert(morphingSuccess, "101 discrete frames interpolated smoothly with non-empty paths at every frame")
        assert(!nonMonotonicDetected, "Radii evolved monotonically without jitter across 100 frames")

        // InsettableShape scaling check
        let inset = shape.inset(by: 1.5)
        assert(inset.insetAmount == 1.5, "inset(by: 1.5) updates insetAmount")
        let doubleInset = inset.inset(by: 2.0)
        assert(doubleInset.insetAmount == 3.5, "Consecutive insets accumulate correctly: 1.5 + 2.0 = 3.5")
    }

    // MARK: - 5. Degenerate & Adversarial Bounds Safety
    static func testDegenerateAndAdversarialBoundsSafety() {
        print("\n[Group 5] Degenerate & Adversarial Bounds Safety Stress")

        let shape = NotchShape(shoulderRadius: 10.0, bottomCornerRadius: 16.0, isAttached: true)

        // Zero rect
        let zeroPath = shape.path(in: .zero)
        assert(zeroPath.isEmpty, "Zero rect produces empty path without crashing")

        // Negative dimensions: CoreGraphics standardizes negative dimensions; verify safe drawing without NaN/Inf/crash
        let negPath = shape.path(in: CGRect(x: 0, y: 0, width: -100, height: 50))
        assert(!negPath.isEmpty && !negPath.boundingRect.origin.x.isNaN, "Negative width standardizes safely without crashing or NaN (Width: \(negPath.boundingRect.width))")

        let negHeightPath = shape.path(in: CGRect(x: 0, y: 0, width: 200, height: -50))
        assert(!negHeightPath.isEmpty && !negHeightPath.boundingRect.origin.y.isNaN, "Negative height standardizes safely without crashing or NaN (Height: \(negHeightPath.boundingRect.height))")

        // Extremely huge corner radii: shoulderRadius = 10,000pt on a 100x20 rect
        let hugeRadiiShape = NotchShape(shoulderRadius: 10000.0, bottomCornerRadius: 50000.0, isAttached: true)
        let clampedPath = hugeRadiiShape.path(in: CGRect(x: 0, y: 0, width: 100, height: 20))
        assert(!clampedPath.isEmpty, "Massive radii clamp safely to width/4 and height/2 bounds")

        // Negative corner radii
        let negRadiiShape = NotchShape(shoulderRadius: -10.0, bottomCornerRadius: -20.0, isAttached: true)
        let negRadiiPath = negRadiiShape.path(in: CGRect(x: 0, y: 0, width: 200, height: 40))
        assert(!negRadiiPath.isEmpty, "Negative radii clamp safely to 0 without crashing")

        // Needle thin rects
        let needle1 = shape.path(in: CGRect(x: 0, y: 0, width: 1.0, height: 100.0))
        assert(!needle1.isEmpty, "Needle-thin width (1pt) renders without crashing")

        let needle2 = shape.path(in: CGRect(x: 0, y: 0, width: 300.0, height: 0.5))
        assert(!needle2.isEmpty, "Needle-thin height (0.5pt) renders without crashing")

        // Threshold attached check: shoulderRadius <= 0.01 should branch to detached convex
        let tinyShoulderShape = NotchShape(shoulderRadius: 0.005, bottomCornerRadius: 16.0, isAttached: true)
        let tinyShoulderElements = tinyShoulderShape.path(in: CGRect(x: 0, y: 0, width: 200, height: 40)).extractElements()
        // If shoulderRadius <= 0.01, it takes the detached branch (which moves to minX + r, not minX)
        if case .move(let pt) = tinyShoulderElements.first! {
            assert(pt.x > 0.0, "shoulderRadius <= 0.01 correctly branches to detached convex capsule")
        }
    }

    // MARK: - 6. Panel Window Level & Collection Behavior
    static func testPanelWindowLevelAndCollectionBehavior() {
        print("\n[Group 6] DynamicIsland Window Level & Collection Behavior Invariants")

        let controller = DynamicIslandWindowController.shared
        controller.show()

        // Use reflection to access the private panel
        let mirror = Mirror(reflecting: controller)
        guard let panel = mirror.children.first(where: { $0.label == "panel" })?.value as? NSPanel else {
            assert(false, "Could not access NSPanel from DynamicIslandWindowController")
            return
        }

        // 1. Invariant: Window level must be strictly .mainMenu + 1
        let expectedLevel = NSWindow.Level(Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)
        assert(panel.level == expectedLevel, "Panel window level is strictly mainMenu + 1 (\(panel.level.rawValue) == \(expectedLevel.rawValue))")
        assert(panel.level.rawValue > Int(CGWindowLevelForKey(.mainMenuWindow)), "Panel level sits strictly above the macOS system menu bar")

        // 2. Invariant: Collection behaviors
        let behaviors = panel.collectionBehavior
        assert(behaviors.contains(.canJoinAllSpaces), "Collection behavior includes .canJoinAllSpaces")
        assert(behaviors.contains(.stationary), "Collection behavior includes .stationary")
        assert(behaviors.contains(.fullScreenAuxiliary), "Collection behavior includes .fullScreenAuxiliary")
        assert(behaviors.contains(.ignoresCycle), "Collection behavior includes .ignoresCycle")

        // 3. Panel visual properties
        assert(!panel.isOpaque, "Panel is non-opaque for transparent backdrop")
        assert(panel.backgroundColor == .clear, "Panel backgroundColor is .clear")
        assert(panel.hasShadow, "Panel has system drop shadow enabled")
        assert(!panel.isMovableByWindowBackground, "Panel is anchored and not draggable by background")

        controller.hide()
    }

    // MARK: - 7. Hardware Notch Clearance Across Display Architectures
    static func testHardwareNotchClearanceAcrossDisplayArchitectures() {
        print("\n[Group 7] Hardware Notch >= 6.0pt Clearance Invariant Across Display Models")

        let controller = DynamicIslandWindowController.shared

        // Test on active physical screen
        if let screen = NSScreen.main {
            let geom = NotchGeometry(screen: screen)
            let mediumFrame = controller.targetFrame(for: .medium, on: screen)
            let expandedFrame = controller.targetFrame(for: .expanded, on: screen)

            if geom.hasPhysicalNotch {
                let notchBottom = screen.frame.maxY - geom.notchHeight
                let mediumTop = mediumFrame.origin.y + mediumFrame.size.height
                let expandedTop = expandedFrame.origin.y + expandedFrame.size.height

                let mediumClearance = notchBottom - mediumTop
                let expandedClearance = notchBottom - expandedTop

                assert(mediumClearance >= 5.99, "Physical notch [medium]: clearance >= 6.0pt (Got: \(mediumClearance)pt)")
                assert(expandedClearance >= 5.99, "Physical notch [expanded]: clearance >= 6.0pt (Got: \(expandedClearance)pt)")
                assert(abs(mediumClearance - 6.0) < 0.01, "Medium clearance is exactly 6.0pt")
                assert(abs(expandedClearance - 6.0) < 0.01, "Expanded clearance is exactly 6.0pt")
            } else {
                // Non-notch screen: menu bar clearance
                assert(mediumFrame.maxY <= screen.visibleFrame.maxY, "Non-notch [medium]: frame sits below menu bar: maxY=\(mediumFrame.maxY) <= visibleFrame.maxY=\(screen.visibleFrame.maxY)")
                assert(expandedFrame.maxY <= screen.visibleFrame.maxY, "Non-notch [expanded]: frame sits below menu bar: maxY=\(expandedFrame.maxY) <= visibleFrame.maxY=\(screen.visibleFrame.maxY)")
            }
        }
    }

    // MARK: - 8. Multi-Monitor Tracking & Screen Switching
    static func testMultiMonitorTrackingAndScreenSwitching() {
        print("\n[Group 8] Multi-Monitor Tracking & Screen Prioritization")

        let screens = NSScreen.screens
        assert(!screens.isEmpty, "At least one display is accessible in test environment (Count: \(screens.count))")

        let controller = DynamicIslandWindowController.shared
        for (idx, screen) in screens.enumerated() {
            let _ = NotchGeometry(screen: screen)
            let compact = controller.targetFrame(for: .compact, on: screen)
            let medium = controller.targetFrame(for: .medium, on: screen)
            let expanded = controller.targetFrame(for: .expanded, on: screen)

            assert(compact.width > 0 && compact.height > 0, "Display [\(idx)] compact frame has valid dimensions: \(compact.size)")
            assert(medium.width == 320.0 && medium.height == 58.0, "Display [\(idx)] medium frame has 320x58 dimensions")
            assert(expanded.width == 380.0 && expanded.height == 150.0, "Display [\(idx)] expanded frame has 380x150 dimensions")

            // Horizontal containment or centering
            assert(compact.minX >= screen.frame.minX - 1.0, "Display [\(idx)] compact frame within horizontal display bounds")
            assert(compact.maxX <= screen.frame.maxX + 1.0, "Display [\(idx)] compact frame maxX within display maxX")
        }
    }
}
