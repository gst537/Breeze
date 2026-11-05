import SwiftUI

/// Mathematical cubic Bézier NotchShape conforming to Shape, Animatable, and InsettableShape.
///
/// Features:
/// - Exact circle/fillet approximation kappa constant: κ = 4*(sqrt(2)-1)/3 ≈ 0.55228475.
/// - Attached mode: Concave upper shoulders (Rs ≈ 8.0–10.0pt) matching the physical MacBook display
///   bezel radius flush at top bezel (minY in view coordinates), descending into vertical flanks,
///   with convex bottom corners (Rb ≈ 14.0–24.0pt).
/// - Detached mode: Floats below notch or menu bar as a sleek rounded card / capsule with convex
///   corners (Rs -> 0), preserving strict >= 6.0pt camera clearance.
/// - Conforms to Animatable for smooth interpolation of shoulderRadius and bottomCornerRadius.
/// - Conforms to InsettableShape for specular rim stroke borders.
public struct NotchShape: Shape, Animatable, InsettableShape {
    /// Circle/fillet approximation kappa constant
    public static let standardKappa: CGFloat = 4.0 * (sqrt(2.0) - 1.0) / 3.0

    /// Concave upper shoulder radius for attached mode (MacBook bezel fillet ≈ 8.0–10.0pt)
    public var shoulderRadius: CGFloat

    /// Convex bottom corner radius (≈ 14.0–24.0pt)
    public var bottomCornerRadius: CGFloat

    /// Whether the shape is attached flush against the physical top display bezel
    public var isAttached: Bool

    /// Inset amount for InsettableShape / strokeBorder support
    public var insetAmount: CGFloat

    // MARK: - Animatable Data

    public var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(shoulderRadius, bottomCornerRadius) }
        set {
            shoulderRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    // MARK: - Initializer

    public init(
        shoulderRadius: CGFloat = 10.0,
        bottomCornerRadius: CGFloat = 16.0,
        isAttached: Bool = true,
        insetAmount: CGFloat = 0.0
    ) {
        self.shoulderRadius = shoulderRadius
        self.bottomCornerRadius = bottomCornerRadius
        self.isAttached = isAttached
        self.insetAmount = insetAmount
    }

    // MARK: - InsettableShape Conformance

    public func inset(by amount: CGFloat) -> NotchShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    // MARK: - Path Construction

    public func path(in rect: CGRect) -> Path {
        let insetRect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        guard insetRect.width > 0 && insetRect.height > 0 else {
            return Path()
        }

        let minX = insetRect.minX
        let maxX = insetRect.maxX
        let minY = insetRect.minY
        let maxY = insetRect.maxY
        let width = insetRect.width
        let height = insetRect.height

        let kappa = NotchShape.standardKappa

        var path = Path()

        if isAttached && shoulderRadius > 0.01 {
            // =========================================================================
            // ATTACHED MODE:
            // Concave upper shoulders flush at top bezel (minY) curving down into vertical
            // flanks, then convex bottom corners curving inward to bottom edge (maxY).
            // =========================================================================
            let rs = max(0.0, min(shoulderRadius, width / 4.0, height / 2.0))
            let rb = max(0.0, min(bottomCornerRadius, (width - 2.0 * rs) / 2.0, height - rs))

            // Start at top-left shoulder origin flush at top bezel
            path.move(to: CGPoint(x: minX, y: minY))

            // 1. Upper Left Concave Shoulder:
            // Tangent at top bezel (minY) is purely horizontal (c1.y == minY)
            // Tangent entering flank (x == minX + rs) is purely vertical (c2.x == minX + rs)
            let ulC1 = CGPoint(x: minX + rs * kappa, y: minY)
            let ulC2 = CGPoint(x: minX + rs, y: minY + rs * (1.0 - kappa))
            let ulEnd = CGPoint(x: minX + rs, y: minY + rs)
            path.addCurve(to: ulEnd, control1: ulC1, control2: ulC2)

            // 2. Left vertical flank descending to bottom-left corner
            path.addLine(to: CGPoint(x: minX + rs, y: maxY - rb))

            // 3. Bottom Left Convex Corner: sweeps down and right into bottom horizontal edge
            let blC1 = CGPoint(x: minX + rs, y: maxY - rb + rb * kappa)
            let blC2 = CGPoint(x: minX + rs + rb - rb * kappa, y: maxY)
            let blEnd = CGPoint(x: minX + rs + rb, y: maxY)
            path.addCurve(to: blEnd, control1: blC1, control2: blC2)

            // 4. Bottom horizontal edge
            path.addLine(to: CGPoint(x: maxX - rs - rb, y: maxY))

            // 5. Bottom Right Convex Corner: sweeps up and right into right vertical flank
            let brC1 = CGPoint(x: maxX - rs - rb + rb * kappa, y: maxY)
            let brC2 = CGPoint(x: maxX - rs, y: maxY - rb + rb * kappa)
            let brEnd = CGPoint(x: maxX - rs, y: maxY - rb)
            path.addCurve(to: brEnd, control1: brC1, control2: brC2)

            // 6. Right vertical flank ascending to upper-right shoulder
            path.addLine(to: CGPoint(x: maxX - rs, y: minY + rs))

            // 7. Upper Right Concave Shoulder: sweeps up and outward to top bezel
            // Tangent leaving vertical flank is purely vertical (urC1.x == maxX - rs)
            // Tangent arriving at top bezel is purely horizontal (urC2.y == minY)
            let urC1 = CGPoint(x: maxX - rs, y: minY + rs * (1.0 - kappa))
            let urC2 = CGPoint(x: maxX - rs * kappa, y: minY)
            let urEnd = CGPoint(x: maxX, y: minY)
            path.addCurve(to: urEnd, control1: urC1, control2: urC2)

            // 8. Top horizontal edge closing the notch along the top screen bezel
            path.addLine(to: CGPoint(x: minX, y: minY))
            path.closeSubpath()
        } else {
            // =========================================================================
            // DETACHED MODE:
            // Floating rounded card / capsule with 4 convex corners of radius bottomCornerRadius.
            // Morphing from attached to detached transitions shoulders into convex rounded corners.
            // =========================================================================
            let r = max(0.0, min(bottomCornerRadius, width / 2.0, height / 2.0))

            path.move(to: CGPoint(x: minX + r, y: minY))

            // Top edge
            path.addLine(to: CGPoint(x: maxX - r, y: minY))

            // Top-Right Convex Corner
            let trC1 = CGPoint(x: maxX - r + r * kappa, y: minY)
            let trC2 = CGPoint(x: maxX, y: minY + r - r * kappa)
            let trEnd = CGPoint(x: maxX, y: minY + r)
            path.addCurve(to: trEnd, control1: trC1, control2: trC2)

            // Right vertical flank
            path.addLine(to: CGPoint(x: maxX, y: maxY - r))

            // Bottom-Right Convex Corner
            let brC1 = CGPoint(x: maxX, y: maxY - r + r * kappa)
            let brC2 = CGPoint(x: maxX - r + r * kappa, y: maxY)
            let brEnd = CGPoint(x: maxX - r, y: maxY)
            path.addCurve(to: brEnd, control1: brC1, control2: brC2)

            // Bottom edge
            path.addLine(to: CGPoint(x: minX + r, y: maxY))

            // Bottom-Left Convex Corner
            let blC1 = CGPoint(x: minX + r - r * kappa, y: maxY)
            let blC2 = CGPoint(x: minX, y: maxY - r + r * kappa)
            let blEnd = CGPoint(x: minX, y: maxY - r)
            path.addCurve(to: blEnd, control1: blC1, control2: blC2)

            // Left vertical flank
            path.addLine(to: CGPoint(x: minX, y: minY + r))

            // Top-Left Convex Corner
            let tlC1 = CGPoint(x: minX, y: minY + r - r * kappa)
            let tlC2 = CGPoint(x: minX + r - r * kappa, y: minY)
            let tlEnd = CGPoint(x: minX + r, y: minY)
            path.addCurve(to: tlEnd, control1: tlC1, control2: tlC2)

            path.closeSubpath()
        }

        return path
    }
}
