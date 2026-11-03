import SwiftUI
import AppKit

public struct DynamicIslandView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    var isExpanded: Bool
    var onToggleExpand: () -> Void

    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init(appState: AppState = .shared, isExpanded: Bool = false, onToggleExpand: @escaping () -> Void = {}) {
        self.appState = appState
        self.isExpanded = isExpanded
        self.onToggleExpand = onToggleExpand
    }

    public var body: some View {
        ZStack {
            if isExpanded {
                expandedIslandView
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                collapsedIslandView
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: isExpanded ? 24 : 16, style: .continuous)
                .fill(Color(red: 0.05, green: 0.05, blue: 0.07).opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: isExpanded ? 24 : 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.20), Color.white.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
        )
        .shadow(color: Color.black.opacity(0.55), radius: 18, x: 0, y: 8)
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isExpanded)
    }

    // MARK: - Collapsed Island View (190 x 32)
    private var collapsedIslandView: some View {
        HStack(spacing: 8) {
            // Left: Mini Artwork Thumbnail
            miniArtworkView(size: 20)

            // Center: Marquee Track Title (compact)
            Text(appState.currentTrack.title.isEmpty ? "YT Music" : appState.currentTrack.title)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(maxWidth: 90, alignment: .leading)

            Spacer()

            // Right: Animated Live EQ Waveform Bars
            liveWaveformBars(isPlaying: appState.currentTrack.isPlaying)
        }
        .padding(.horizontal, 8)
        .frame(width: 190, height: 32)
        .contentShape(Rectangle())
        .onTapGesture {
            onToggleExpand()
        }
    }

    // MARK: - Expanded Island View (360 x 124)
    private var expandedIslandView: some View {
        VStack(spacing: 10) {
            // Header Row: Artwork + Title/Artist + Like
            HStack(spacing: 12) {
                miniArtworkView(size: 46)

                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.currentTrack.title.isEmpty ? "No Track Playing" : appState.currentTrack.title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                        .lineLimit(1)
                }

                Spacer()

                // Like Button
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                        appState.toggleLike()
                    }
                }) {
                    Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .white.opacity(0.7))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
            }

            // Scrubber Bar
            GeometryReader { geo in
                let total = max(appState.currentTrack.duration, 1.0)
                let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime
                let progress = min(max(current / total, 0.0), 1.0)
                let width = geo.size.width

                VStack(spacing: 3) {
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                            .frame(height: 3.5)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(width * progress, 3.5), height: 3.5)
                    }
                    .frame(height: 10)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                isScrubbing = true
                                let clamped = min(max(val.location.x, 0), width)
                                scrubTime = (clamped / width) * total
                            }
                            .onEnded { val in
                                let clamped = min(max(val.location.x, 0), width)
                                appState.seek(to: (clamped / width) * total)
                                isScrubbing = false
                            }
                    )

                    HStack {
                        Text(formatTime(current))
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                        Spacer()
                        Text("-\(formatTime(max(total - current, 0)))")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
            .frame(height: 18)

            // Transport Control Buttons
            HStack(spacing: 28) {
                Button(action: { appState.previous() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

                Button(action: { appState.togglePlay() }) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.16))
                            .frame(width: 32, height: 32)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)

                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: 360, height: 124)
    }

    // MARK: - Mini Artwork Thumbnail
    private func miniArtworkView(size: CGFloat) -> some View {
        Group {
            if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        artworkPlaceholder(size: size)
                    }
                }
            } else {
                artworkPlaceholder(size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size > 30 ? 10 : 5, style: .continuous))
    }

    private func artworkPlaceholder(size: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: size > 30 ? 10 : 5, style: .continuous)
                .fill(Color.white.opacity(0.1))
            Image(systemName: "music.note")
                .font(.system(size: size * 0.45))
                .foregroundColor(.white.opacity(0.7))
        }
    }

    // MARK: - Live EQ Waveform Bars
    private func liveWaveformBars(isPlaying: Bool) -> some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let count = 4

            HStack(spacing: 2.5) {
                ForEach(0..<count, id: \.self) { i in
                    let phase = Double(i) * 1.3
                    let heightFactor = isPlaying ? (0.35 + 0.65 * abs(sin(time * 5.0 + phase))) : 0.3
                    let barHeight: CGFloat = max(16.0 * heightFactor, 3.0)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 3, height: barHeight)
                }
            }
            .frame(width: 22, height: 18)
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

