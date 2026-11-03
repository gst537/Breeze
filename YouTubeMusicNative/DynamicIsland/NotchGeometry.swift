import AppKit

public struct NotchGeometry: Equatable {
    public static var notchScreen: NSScreen? {
        NSScreen.screens.first(where: { $0.auxiliaryTopLeftArea != nil }) ?? NSScreen.main ?? NSScreen.screens.first
    }

    public let hasPhysicalNotch: Bool
    public let notchWidth: CGFloat
    public let notchHeight: CGFloat
    public let notchX: CGFloat
    public let notchY: CGFloat

    public var collapsedWidth: CGFloat {
        // Wings on both sides of the notch (each wing ~90pt)
        notchWidth + 180.0
    }

    public var collapsedHeight: CGFloat {
        max(notchHeight, 32.0)
    }

    public var expandedWidth: CGFloat {
        380.0
    }

    public var expandedHeight: CGFloat {
        150.0
    }

    public init(screen: NSScreen? = NotchGeometry.notchScreen) {
        guard let screen = screen else {
            self.hasPhysicalNotch = false
            self.notchWidth = 180.0
            self.notchHeight = 32.0
            self.notchX = 660.0
            self.notchY = 868.0
            return
        }

        let frame = screen.frame
        let leftArea = screen.auxiliaryTopLeftArea
        let rightArea = screen.auxiliaryTopRightArea

        if let left = leftArea, let right = rightArea, left.width > 0, right.width > 0 {
            // Hardware Notch detected (MacBook Pro 14"/16", MacBook Air M2/M3)
            self.hasPhysicalNotch = true
            let nWidth = max(right.origin.x - (left.origin.x + left.size.width), 160.0)
            let nHeight = max(frame.maxY - left.maxY + left.size.height, 32.0)
            self.notchWidth = nWidth
            self.notchHeight = nHeight
            self.notchX = left.origin.x + left.size.width
            self.notchY = frame.maxY - nHeight
        } else {
            // Screen without physical notch (External displays / older Macs)
            self.hasPhysicalNotch = false
            let nWidth = 180.0
            let nHeight = 32.0
            self.notchWidth = nWidth
            self.notchHeight = nHeight
            self.notchX = frame.midX - (nWidth / 2.0)
            self.notchY = frame.maxY - nHeight
        }
    }
}
