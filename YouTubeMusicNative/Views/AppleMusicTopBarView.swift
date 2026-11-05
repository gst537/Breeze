import SwiftUI
import AppKit

public struct AppleMusicTopBarView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared
    @ObservedObject private var islandController = DynamicIslandWindowController.shared

    @State private var volume: Double = 1.0
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init(appState: AppState = .shared) {
        self.appState = appState
        _volume = State(initialValue: appState.currentTrack.volume)
    }

    public var body: some View {
        HStack(spacing: 16) {
            // Left: Traffic light spacer + Transport controls
            leftControlsSection

            Spacer()

            // Center: Apple Music Scrubber Capsule
            centerPlayerCapsule

            Spacer()

            // Right: Volume Slider & Utility Buttons
            rightUtilitiesSection
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(height: 54)
        .background(.ultraThinMaterial)
        .overlay(
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 0.5),
            alignment: .bottom
        )
        .onReceive(appState.$currentTrack) { track in
            if abs(volume - track.volume) > 0.05 && !isScrubbing {
                volume = track.volume
            }
            if !track.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: track.artworkUrl)
            }
        }
    }

    // MARK: - Left Controls
    private var leftControlsSection: some View {
        HStack(spacing: 12) {
            // Spacer for traffic lights in full screen or windowed
            Spacer()
                .frame(width: 64)

            // Shuffle Button
            Button(action: { appState.toggleShuffle() }) {
                Image(systemName: "shuffle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(appState.currentTrack.isShuffled ? crimson : .secondary)
            }
            .buttonStyle(.plain)
            .help("Shuffle")

            // Previous Button
            Button(action: { appState.previous() }) {
                Image(systemName: "backward.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.primary.opacity(0.85))
            }
            .buttonStyle(.plain)
            .help("Previous Track (⌥⌘←)")

            // Play/Pause Button
            Button(action: { appState.togglePlay() }) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 32, height: 32)

                    Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.primary)
                        .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                }
            }
            .buttonStyle(.plain)
            .help("Play / Pause (⌥⌘Space)")

            // Next Button
            Button(action: { appState.next() }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.primary.opacity(0.85))
            }
            .buttonStyle(.plain)
            .help("Next Track (⌥⌘→)")

            // Repeat Button
            Button(action: { appState.toggleRepeat() }) {
                Image(systemName: repeatIconName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .secondary)
            }
            .buttonStyle(.plain)
            .help("Repeat")
        }
    }

    private var repeatIconName: String {
        switch appState.currentTrack.repeatMode {
        case "ONE": return "repeat.1"
        case "ALL": return "repeat"
        default: return "repeat"
        }
    }

    // MARK: - Center Apple Music Scrubber Capsule
    private var centerPlayerCapsule: some View {
        HStack(spacing: 10) {
            // Mini Album Thumbnail
            Group {
                if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                    AsyncImage(url: url) { phase in
                        if let img = phase.image {
                            img
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            placeholderArt
                        }
                    }
                } else {
                    placeholderArt
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)

            // Track Details + Scrubber Bar
            VStack(spacing: 3) {
                // Title and Artist
                HStack(spacing: 6) {
                    Text(appState.currentTrack.title.isEmpty ? "Not Playing" : appState.currentTrack.title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if !appState.currentTrack.artist.isEmpty {
                        Text("—")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary.opacity(0.6))

                        Text(appState.currentTrack.artist)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    // Time labels
                    let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime
                    Text(formatTime(current))
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)

                    Text("/")
                        .font(.system(size: 9.5))
                        .foregroundColor(.secondary.opacity(0.5))

                    Text(formatTime(appState.currentTrack.duration))
                        .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary.opacity(0.7))
                }

                // Interactive Scrubber Line
                GeometryReader { geo in
                    let total = max(appState.currentTrack.duration, 1.0)
                    let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime
                    let progress = min(max(current / total, 0.0), 1.0)
                    let barWidth = geo.size.width

                    ZStack(alignment: .leading) {
                        // Background track
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 3)

                        // Progress fill
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(barWidth * progress, 3), height: 3)
                    }
                    .frame(height: 10)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                isScrubbing = true
                                let clampedX = min(max(value.location.x, 0), barWidth)
                                scrubTime = (clampedX / barWidth) * total
                            }
                            .onEnded { value in
                                let clampedX = min(max(value.location.x, 0), barWidth)
                                let seekTarget = (clampedX / barWidth) * total
                                appState.seek(to: seekTarget)
                                isScrubbing = false
                            }
                    )
                }
                .frame(height: 6)
            }
            .frame(width: 320)

            // Like / Heart button
            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                    appState.toggleLike()
                }
            }) {
                Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .secondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .help("Like Track")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(0.09), lineWidth: 0.5)
        )
    }

    private var placeholderArt: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.white.opacity(0.08))
            Image(systemName: "music.note")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Right Utilities
    private var rightUtilitiesSection: some View {
        HStack(spacing: 12) {
            // Volume Slider
            HStack(spacing: 6) {
                Image(systemName: volume == 0 ? "speaker.slash.fill" : "speaker.wave.1.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Slider(value: $volume, in: 0...1) { _ in
                    appState.setVolume(volume)
                }
                .frame(width: 80)
                .tint(colorExtractor.primaryColor)

                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }

            // Quick Search Button
            Button(action: { appState.toggleQuickSearch() }) {
                HStack(spacing: 4) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .medium))
                    Text("⌘K")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.07)))
            }
            .buttonStyle(.plain)
            .help("Quick Search (⌘K)")

            // MiniPlayer Button
            Button(action: { appState.toggleMiniPlayer() }) {
                Image(systemName: "pip.enter")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondary)
                    .padding(5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.07)))
            }
            .buttonStyle(.plain)
            .help("Apple Music MiniPlayer (⌥⌘M / ⇧⌘M)")

            // Dynamic Island Toggle Button
            Button(action: { islandController.toggle() }) {
                Image(systemName: "capsule.portrait.fill")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(islandController.isVisible ? crimson : .secondary)
                    .padding(5)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.07)))
            }
            .buttonStyle(.plain)
            .help("Toggle Dynamic Island (⌥⌘I)")
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
