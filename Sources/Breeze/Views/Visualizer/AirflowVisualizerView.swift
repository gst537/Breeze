import SwiftUI

// MARK: - AirflowVisualizerView

/// "Airflow" Dynamic Ambient Stage & Live Audio Reactive Visualizer.
/// Renders a fluid multi-harmonic waveform canvas with an aurora particle field
/// that softly breathes and pulses with the music's playback dynamics.
struct AirflowVisualizerView: View {
    @Environment(PlayerService.self) private var playerService
    @Environment(\.colorScheme) private var colorScheme

    var isCompact: Bool = false
    var showsParticles: Bool = true

    @State private var palette: ColorExtractor.ColorPalette = .default

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0) // #00D2FF Breeze Cyan

    var body: some View {
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let isPlaying = self.playerService.isPlaying
            let speed: Double = isPlaying ? 1.4 : 0.4
            let amplitudeMultiplier: Double = isPlaying ? 1.0 : 0.35

            ZStack {
                // Background deep glow
                RadialGradient(
                    colors: [
                        self.palette.primary.opacity(isPlaying ? 0.35 : 0.15),
                        self.cyanAccent.opacity(isPlaying ? 0.20 : 0.08),
                        Color.black.opacity(0.85),
                        Color.black,
                    ],
                    center: .center,
                    startRadius: 20,
                    endRadius: 600
                )

                // Reactive sinusoidal multi-harmonic canvas
                Canvas { context, size in
                    self.drawAirflowWaves(
                        context: &context,
                        size: size,
                        time: now * speed,
                        amplitude: amplitudeMultiplier
                    )
                }
                .blendMode(.screen)

                // Ambient floating glow particles
                if self.showsParticles && !self.isCompact {
                    Canvas { context, size in
                        self.drawParticles(
                            context: &context,
                            size: size,
                            time: now * speed * 0.5
                        )
                    }
                    .blendMode(.plusLighter)
                }
            }
        }
        .task(id: self.playerService.currentTrack?.thumbnailURL) {
            await self.loadPalette()
        }
    }

    private func drawAirflowWaves(
        context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        amplitude: Double
    ) {
        let width = size.width
        let height = size.height
        let midY = height * 0.55

        // Harmonic layer configs: (frequency, phaseOffset, heightRatio, color)
        let harmonics: [(freq: Double, phase: Double, amp: Double, color: Color, opacity: Double)] = [
            (0.012, time * 1.2, 38.0 * amplitude, self.cyanAccent, 0.45),
            (0.018, time * 1.5 + 1.2, 28.0 * amplitude, self.palette.primary, 0.40),
            (0.024, time * 0.9 + 2.5, 20.0 * amplitude, self.palette.secondary, 0.35),
            (0.008, time * 1.8 + 4.0, 48.0 * amplitude, self.cyanAccent.opacity(0.8), 0.25),
        ]

        for harmonic in harmonics {
            var path = Path()
            path.move(to: CGPoint(x: 0, y: height))
            path.addLine(to: CGPoint(x: 0, y: midY))

            let step: CGFloat = 4.0
            var x: CGFloat = 0
            while x <= width + step {
                let sin1 = sin(x * harmonic.freq + harmonic.phase)
                let cos1 = cos(x * harmonic.freq * 0.6 - harmonic.phase * 0.7)
                let y = midY + CGFloat(sin1 * harmonic.amp + cos1 * (harmonic.amp * 0.4))
                path.addLine(to: CGPoint(x: x, y: y))
                x += step
            }

            path.addLine(to: CGPoint(x: width, y: height))
            path.closeSubpath()

            context.fill(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        harmonic.color.opacity(harmonic.opacity),
                        harmonic.color.opacity(0.02),
                        Color.clear,
                    ]),
                    startPoint: CGPoint(x: width * 0.5, y: midY - harmonic.amp),
                    endPoint: CGPoint(x: width * 0.5, y: height)
                )
            )
        }
    }

    private func drawParticles(
        context: inout GraphicsContext,
        size: CGSize,
        time: Double
    ) {
        let count = 16
        for index in 0..<count {
            let offset = Double(index) * 2.3
            let progress = (time + offset).truncatingRemainder(dividingBy: 10.0) / 10.0
            let x = CGFloat((sin(time * 0.3 + offset) * 0.4 + 0.5) * Double(size.width))
            let y = CGFloat(Double(size.height) * (1.0 - progress))
            let radius = CGFloat(3.0 + sin(offset) * 2.5)
            let particleColor = index % 2 == 0 ? self.cyanAccent : self.palette.primary
            let alpha = sin(progress * .pi) * 0.4

            let rect = CGRect(
                x: x - radius,
                y: y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.fill(
                Path(ellipseIn: rect),
                with: .color(particleColor.opacity(alpha))
            )
        }
    }

    private func loadPalette() async {
        guard let url = self.playerService.currentTrack?.thumbnailURL else {
            self.palette = .default
            return
        }
        self.palette = await ColorExtractor.cachedPalette(for: url)
    }
}
