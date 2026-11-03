import SwiftUI
import AppKit

public struct AtollDynamicIslandView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    let geometry: NotchGeometry
    let isExpanded: Bool
    let onToggleExpand: () -> Void

    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public init(
        appState: AppState = .shared,
        geometry: NotchGeometry = NotchGeometry(),
        isExpanded: Bool = false,
        onToggleExpand: @escaping () -> Void = {}
    ) {
        self.appState = appState
        self.geometry = geometry
        self.isExpanded = isExpanded
        self.onToggleExpand = onToggleExpand
    }

    public var body: some View {
        ZStack {
            if isExpanded {
                expandedAtollCard
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
            } else {
                collapsedNotchWings
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: isExpanded ? 24 : 16, style: .continuous)
                .fill(Color(red: 0.02, green: 0.02, blue: 0.03))
        )
        .overlay(
            RoundedRectangle(cornerRadius: isExpanded ? 24 : 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.18), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
        )
        .shadow(color: Color.black.opacity(0.65), radius: isExpanded ? 24 : 12, x: 0, y: isExpanded ? 10 : 4)
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isExpanded)
    }

    // MARK: - 1. Collapsed Notch Wings (Atoll Model)
    private var collapsedNotchWings: some View {
        HStack(spacing: 0) {
            // Left Wing: Mini Album Art + Mini Title/Note
            HStack(spacing: 6) {
                miniArtworkThumbnail(size: 20)

                Text(appState.currentTrack.title.isEmpty ? "YT Music" : appState.currentTrack.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            .frame(width: 86, alignment: .leading)
            .padding(.leading, 8)

            // Center: Black Hardware Notch Spacer
            Spacer()
                .frame(width: max(geometry.notchWidth - 20.0, 120.0))

            // Right Wing: Live Equalizer Bars + Remaining Time
            HStack(spacing: 6) {
                Spacer()

                liveNeonWaveform(isPlaying: appState.currentTrack.isPlaying)

                let current = appState.currentTrack.currentTime
                Text(formatCompactTime(current))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.75))
            }
            .frame(width: 86, alignment: .trailing)
            .padding(.trailing, 8)
        }
        .frame(width: geometry.collapsedWidth, height: geometry.collapsedHeight)
        .contentShape(Rectangle())
        .onTapGesture {
            onToggleExpand()
        }
    }

    // MARK: - 2. Expanded Liquid Atoll Card (380 x 150)
    private var expandedAtollCard: some View {
        VStack(spacing: 12) {
            // Header: Glowing High-Res Art + Metadata + Like
            HStack(spacing: 12) {
                ZStack {
                    // Ambient color glow behind art
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(colorExtractor.primaryColor.opacity(0.35))
                        .blur(radius: 8)

                    miniArtworkThumbnail(size: 52)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(appState.currentTrack.title.isEmpty ? "No Track Playing" : appState.currentTrack.title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.68))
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
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .white.opacity(0.65))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .help("Like Track")
            }

            // Middle: Interactive Liquid Scrubber
            liquidScrubberSection

            // Bottom: Complete Transport Controls (Shuffle, Prev, Play/Pause, Next, Repeat)
            HStack(spacing: 24) {
                // Shuffle
                Button(action: { appState.toggleShuffle() }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(appState.currentTrack.isShuffled ? crimson : .white.opacity(0.6))
                }
                .buttonStyle(.plain)
                .help("Shuffle")

                Spacer()

                // Previous
                Button(action: { appState.previous() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
                .help("Previous Track (⌥⌘←)")

                // Play / Pause Circle
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.68)) {
                        appState.togglePlay()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(crimsonGradient)
                            .frame(width: 36, height: 36)
                            .shadow(color: crimson.opacity(0.4), radius: 6, x: 0, y: 2)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)
                .help("Play / Pause (⌥⌘Space)")

                // Next
                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
                .help("Next Track (⌥⌘→)")

                Spacer()

                // Repeat
                Button(action: { appState.toggleRepeat() }) {
                    Image(systemName: repeatIconName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .white.opacity(0.6))
                }
                .buttonStyle(.plain)
                .help("Repeat")
            }
            .padding(.horizontal, 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: geometry.expandedWidth, height: geometry.expandedHeight)
    }

    private var repeatIconName: String {
        switch appState.currentTrack.repeatMode {
        case "ONE": return "repeat.1"
        case "ALL": return "repeat"
        default: return "repeat"
        }
    }

    // MARK: - Scrubber Section
    private var liquidScrubberSection: some View {
        GeometryReader { geo in
            let total = max(appState.currentTrack.duration, 1.0)
            let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime
            let progress = min(max(current / total, 0.0), 1.0)
            let width = geo.size.width

            VStack(spacing: 4) {
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.15))
                        .frame(height: 4)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(width * progress, 4), height: 4)
                }
                .frame(height: 12)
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
        .frame(height: 22)
    }

    // MARK: - Subviews & Helpers
    private func miniArtworkThumbnail(size: CGFloat) -> some View {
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
                .fill(Color.white.opacity(0.12))
            Image(systemName: "music.note")
                .font(.system(size: size * 0.45))
                .foregroundColor(.white.opacity(0.7))
        }
    }

    private func liveNeonWaveform(isPlaying: Bool) -> some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let count = 4

            HStack(spacing: 2) {
                ForEach(0..<count, id: \.self) { i in
                    let phase = Double(i) * 1.4
                    let heightFactor = isPlaying ? (0.35 + 0.65 * abs(sin(time * 5.5 + phase))) : 0.28
                    let barHeight: CGFloat = max(15.0 * heightFactor, 3.0)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 2.5, height: barHeight)
                }
            }
            .frame(width: 18, height: 16)
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private func formatCompactTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
