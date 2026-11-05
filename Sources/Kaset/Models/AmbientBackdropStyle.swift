import SwiftUI

// MARK: - AmbientBackdropStyle

/// The visual style of the ambient backdrop.
enum AmbientBackdropStyle: String, CaseIterable, Identifiable, Sendable {
    /// No ambient — the plain window background.
    case off
    /// A steady (non-drifting) soft version of the aurora glow.
    case soft
    /// Drifting multi-color aurora from the static thumbnail.
    case glow
    /// Drifting aurora whose colors crossfade through the storyboard
    /// sprite-sheet cells as the video plays.
    case live

    var id: String {
        self.rawValue
    }

    /// The styles a user can choose in Settings.
    static var userSelectableCases: [AmbientBackdropStyle] {
        [.soft, .glow, .live]
    }

    /// User-facing name shown in Settings.
    var displayName: String {
        switch self {
        case .off: String(localized: "Off")
        case .soft: String(localized: "Soft")
        case .glow: String(localized: "Glow")
        case .live: String(localized: "Live")
        }
    }
}

