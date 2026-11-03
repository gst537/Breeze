import SwiftUI
import AppKit

public struct FluidAuroraMeshView: View {
    @ObservedObject var colorExtractor: ColorExtractor = .shared
    let isPlaying: Bool

    public init(colorExtractor: ColorExtractor = .shared, isPlaying: Bool = true) {
        self.colorExtractor = colorExtractor
        self.isPlaying = isPlaying
    }

    public var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let speed = isPlaying ? 0.35 : 0.08

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                // Moving orb center coordinates
                let orb1X = w * (0.35 + 0.15 * sin(time * speed))
                let orb1Y = h * (0.30 + 0.12 * cos(time * speed * 0.8))

                let orb2X = w * (0.75 + 0.12 * cos(time * speed * 0.9))
                let orb2Y = h * (0.45 + 0.15 * sin(time * speed * 1.1))

                let orb3X = w * (0.50 + 0.18 * sin(time * speed * 0.7 + 1.2))
                let orb3Y = h * (0.75 + 0.10 * cos(time * speed * 0.6))

                ZStack {
                    // Base deep obsidian layer
                    Color(red: 0.04, green: 0.04, blue: 0.05)
                        .ignoresSafeArea()

                    // Orb 1: Primary Dominant Glow
                    Circle()
                        .fill(colorExtractor.primaryColor.opacity(isPlaying ? 0.28 : 0.15))
                        .frame(width: max(w, h) * 0.85, height: max(w, h) * 0.85)
                        .position(x: orb1X, y: orb1Y)
                        .blur(radius: 90)

                    // Orb 2: Secondary Accent Glow
                    Circle()
                        .fill(colorExtractor.secondaryColor.opacity(isPlaying ? 0.24 : 0.12))
                        .frame(width: max(w, h) * 0.75, height: max(w, h) * 0.75)
                        .position(x: orb2X, y: orb2Y)
                        .blur(radius: 80)

                    // Orb 3: Harmonizing Deep Hue
                    Circle()
                        .fill(colorExtractor.primaryColor.opacity(isPlaying ? 0.18 : 0.08))
                        .frame(width: max(w, h) * 0.65, height: max(w, h) * 0.65)
                        .position(x: orb3X, y: orb3Y)
                        .blur(radius: 70)

                    // Soft vignette overlay
                    RadialGradient(
                        gradient: Gradient(colors: [Color.clear, Color.black.opacity(0.65)]),
                        center: .center,
                        startRadius: min(w, h) * 0.35,
                        endRadius: max(w, h) * 0.75
                    )
                    .ignoresSafeArea()
                }
            }
        }
        .ignoresSafeArea()
    }
}

