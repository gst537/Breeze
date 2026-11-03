import SwiftUI
import AppKit

public struct AuroraVisualizerView: View {
    @ObservedObject var appState: AppState

    @State private var rotationDegrees: Double = 0.0

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let electricViolet = Color(red: 0.58, green: 0.16, blue: 0.96)
    private let neonPink = Color(red: 1.0, green: 0.28, blue: 0.62)
    private let cyanGlow = Color(red: 0.15, green: 0.78, blue: 1.0)

    private let visualizerGradient = LinearGradient(
        colors: [
            Color(red: 1.0, green: 0.22, blue: 0.36),
            Color(red: 0.68, green: 0.18, blue: 0.95),
            Color(red: 0.18, green: 0.68, blue: 1.0)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let isPlaying = appState.currentTrack.isPlaying

            VStack(spacing: 0) {
                Spacer()

                // Centerpiece: Glowing Vinyl Record + Reactive Aurora Ribbons
                ZStack {
                    // Layer 1: Ambient pulsating fluid aurora canvas
                    auroraWavesCanvas(time: time, isPlaying: isPlaying)
                        .frame(height: 280)

                    // Layer 2: Center vinyl record with ambient glow
                    centerVinylRecord(time: time, isPlaying: isPlaying)
                }

                Spacer()

                // Layer 3: 32-Band Neon Frequency Spectrum Equalizer
                frequencySpectrumView(time: time, isPlaying: isPlaying)
                    .frame(height: 70)
                    .padding(.horizontal, 48)

                Spacer()
                    .frame(height: 24)

                // Bottom Compact Playback Controls & Scrubber
                compactBottomStage
                    .padding(.horizontal, 48)
                    .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Center Vinyl Record
    private func centerVinylRecord(time: TimeInterval, isPlaying: Bool) -> some View {
        let pulse = isPlaying ? (1.0 + 0.06 * sin(time * 3.5)) : 1.0

        return ZStack {
            // Ambient reactive glow behind vinyl
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [crimson.opacity(0.35), electricViolet.opacity(0.15), Color.clear]),
                        center: .center,
                        startRadius: 80,
                        endRadius: 210
                    )
                )
                .frame(width: 420 * pulse, height: 420 * pulse)
                .blur(radius: 28)

            // Vinyl Base Disc
            Circle()
                .fill(Color(red: 0.06, green: 0.06, blue: 0.08))
                .frame(width: 260, height: 260)
                .shadow(color: Color.black.opacity(0.65), radius: 24, x: 0, y: 12)

            // Vinyl Grooves (Concentric Circles)
            ForEach(0..<4) { i in
                Circle()
                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
                    .frame(width: CGFloat(160 + i * 22), height: CGFloat(160 + i * 22))
            }

            // Central Artwork
            Group {
                if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                    AsyncImage(url: url) { phase in
                        if let img = phase.image {
                            img.resizable()
                               .aspectRatio(contentMode: .fill)
                        } else {
                            placeholderArtwork
                        }
                    }
                } else {
                    placeholderArtwork
                }
            }
            .frame(width: 120, height: 120)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1.5))

            // Center Spindle Hole
            Circle()
                .fill(Color(red: 0.03, green: 0.03, blue: 0.04))
                .frame(width: 18, height: 18)
                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
        }
        .rotationEffect(.degrees(isPlaying ? time * 45 : rotationDegrees))
    }

    private var placeholderArtwork: some View {
        ZStack {
            Color(red: 0.12, green: 0.12, blue: 0.14)
            Image(systemName: "music.note")
                .font(.system(size: 32, weight: .semibold))
                .foregroundColor(crimson)
        }
    }

    // MARK: - Fluid Aurora Waves Canvas
    private func auroraWavesCanvas(time: TimeInterval, isPlaying: Bool) -> some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let midY = h * 0.5
            let speed = isPlaying ? 1.6 : 0.4
            let amp = isPlaying ? (h * 0.24 * appState.currentTrack.volume) : 8.0

            // Draw 3 layered harmonic sine ribbons
            for layer in 0..<3 {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: midY))

                let phaseOffset = Double(layer) * 1.4
                let freq = 0.008 + Double(layer) * 0.003

                for x in stride(from: 0, through: w, by: 4) {
                    let y = midY + CGFloat(sin((Double(x) * freq) + (time * speed) + phaseOffset)) * amp
                                 + CGFloat(cos((Double(x) * 0.004) - (time * speed * 0.7))) * (amp * 0.35)
                    path.addLine(to: CGPoint(x: x, y: y))
                }

                let color: Color
                switch layer {
                case 0: color = crimson.opacity(0.45)
                case 1: color = electricViolet.opacity(0.35)
                default: color = cyanGlow.opacity(0.3)
                }

                context.stroke(path, with: .color(color), lineWidth: CGFloat(3.5 - Double(layer) * 0.8))
            }
        }
    }

    // MARK: - 32-Band Neon Frequency Spectrum
    private func frequencySpectrumView(time: TimeInterval, isPlaying: Bool) -> some View {
        HStack(spacing: 5) {
            ForEach(0..<32) { i in
                let harmonic = isPlaying
                    ? max(6.0, abs(sin(time * 3.8 + Double(i) * 0.32) * 52.0 * appState.currentTrack.volume)
                                + cos(time * 1.8 + Double(i) * 0.45) * 12.0)
                    : 4.0

                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.22, blue: 0.36),
                                Color(red: 0.65, green: 0.18, blue: 0.95)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: CGFloat(harmonic))
                    .frame(maxWidth: .infinity)
                    .shadow(color: crimson.opacity(isPlaying ? 0.35 : 0.0), radius: 3)
            }
        }
    }

    // MARK: - Bottom Scrubber & Transport
    private var compactBottomStage: some View {
        VStack(spacing: 12) {
            // Track Info
            VStack(spacing: 4) {
                Text(appState.currentTrack.title.isEmpty ? "No Track Playing" : appState.currentTrack.title)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Text(appState.currentTrack.artist.isEmpty ? "Select a track to start playback" : appState.currentTrack.artist)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            // Scrubber
            ScrubberView(
                currentTime: appState.currentTrack.currentTime,
                duration: appState.currentTrack.duration,
                onSeek: { newTime in
                    appState.seek(to: newTime)
                }
            )
            .frame(maxWidth: 580)

            // Playback controls
            HStack(spacing: 24) {
                Button(action: { appState.previous() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.primary.opacity(0.85))
                }
                .buttonStyle(.plain)

                Button(action: { appState.togglePlay() }) {
                    ZStack {
                        Circle()
                            .fill(visualizerGradient)
                            .frame(width: 44, height: 44)
                            .shadow(color: crimson.opacity(0.4), radius: 8)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.white)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1.5)
                    }
                }
                .buttonStyle(.plain)

                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.primary.opacity(0.85))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 640)
    }
}
