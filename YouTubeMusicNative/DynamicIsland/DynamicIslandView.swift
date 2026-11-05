import SwiftUI
import AppKit

public struct DynamicIslandView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    public let mode: IslandMode
    public let onToggleExpand: () -> Void

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Initializers

    public init(
        appState: AppState = .shared,
        mode: IslandMode = .compact,
        onToggleExpand: @escaping () -> Void = {}
    ) {
        self.appState = appState
        self.mode = mode
        self.onToggleExpand = onToggleExpand
    }

    /// Backward-compatible initializer for Milestone 7 & existing callers
    public init(
        appState: AppState = .shared,
        isExpanded: Bool,
        onToggleExpand: @escaping () -> Void = {}
    ) {
        self.init(
            appState: appState,
            mode: isExpanded ? .expanded : .compact,
            onToggleExpand: onToggleExpand
        )
    }

    public var isExpanded: Bool {
        mode == .expanded
    }

    // MARK: - Body View Hierarchy

    public var body: some View {
        ZStack {
            switch mode {
            case .compact:
                collapsedPillView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            case .medium:
                mediumPillView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.97)),
                        removal: .opacity.combined(with: .scale(scale: 0.97))
                    ))
            case .expanded:
                expandedPillView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            }
        }
        .frame(width: containerWidth, height: containerHeight)
        .background(
            ZStack {
                islandShape
                    .fill(.ultraThinMaterial)

                islandShape
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.08, green: 0.08, blue: 0.10).opacity(0.88),
                                Color(red: 0.03, green: 0.03, blue: 0.04).opacity(0.96)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        )
        .overlay(
            islandShape
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.28),
                            Color.white.opacity(0.08),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.75
                )
        )
        .shadow(
            color: Color.black.opacity(mode == .compact ? 0.40 : 0.55),
            radius: mode == .compact ? 10 : (mode == .medium ? 16 : 22),
            x: 0,
            y: mode == .compact ? 3 : (mode == .medium ? 6 : 9)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onToggleExpand()
        }
        .animation(.spring(response: 0.36, dampingFraction: 0.78, blendDuration: 0), value: mode)
    }

    private var islandShape: NotchShape {
        NotchShape(
            shoulderRadius: mode == .compact ? 10.0 : 0.0,
            bottomCornerRadius: cornerRadius,
            isAttached: false
        )
    }

    private var containerWidth: CGFloat {
        switch mode {
        case .compact: return 210.0
        case .medium: return 320.0
        case .expanded: return 380.0
        }
    }

    private var containerHeight: CGFloat {
        switch mode {
        case .compact: return 32.0
        case .medium: return 58.0
        case .expanded: return 150.0
        }
    }

    private var cornerRadius: CGFloat {
        switch mode {
        case .compact: return 16
        case .medium: return 20
        case .expanded: return 24
        }
    }

    // MARK: - 1. Collapsed Pill View (210 x 32)
    private var collapsedPillView: some View {
        HStack(spacing: 8) {
            ArtworkImageView(
                urlString: appState.currentTrack.artworkUrl,
                size: 22,
                showAmbientGlow: false
            )

            VStack(alignment: .leading, spacing: 1) {
                Text(appState.currentTrack.title.isEmpty ? "YouTube Music" : appState.currentTrack.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)

                if !appState.currentTrack.artist.isEmpty {
                    Text(appState.currentTrack.artist)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: 96, alignment: .leading)

            Spacer(minLength: 4)

            liveWaveformBars(isPlaying: appState.currentTrack.isPlaying)

            Text(formatTime(appState.currentTrack.currentTime))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(.horizontal, 8)
        .frame(width: 210, height: 32)
    }

    // MARK: - 2. Medium Pill View (320 x 58)
    private var mediumPillView: some View {
        HStack(spacing: 12) {
            ArtworkImageView(
                urlString: appState.currentTrack.artworkUrl,
                size: 38,
                showAmbientGlow: true
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(appState.currentTrack.title.isEmpty ? "No Track Playing" : appState.currentTrack.title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.68))
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 8) {
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.68)) {
                        appState.togglePlay()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(crimsonGradient)
                            .frame(width: 30, height: 30)
                            .shadow(color: crimson.opacity(0.35), radius: 4, x: 0, y: 1.5)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)

                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: 320, height: 58)
    }

    // MARK: - 3. Expanded Pill View (380 x 150)
    private var expandedPillView: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ArtworkImageView(
                    urlString: appState.currentTrack.artworkUrl,
                    size: 52,
                    showAmbientGlow: true
                )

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
            }

            // Reused ScrubberView
            ScrubberView(
                currentTime: appState.currentTrack.currentTime,
                duration: max(appState.currentTrack.duration, 1.0),
                onSeek: { targetTime in
                    appState.seek(to: targetTime)
                }
            )
            .frame(height: 24)

            // Transport Controls
            HStack(spacing: 24) {
                Button(action: { appState.toggleShuffle() }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(appState.currentTrack.isShuffled ? crimson : .white.opacity(0.6))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: { appState.previous() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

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

                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: { appState.toggleRepeat() }) {
                    Image(systemName: repeatIconName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .white.opacity(0.6))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: 380, height: 150)
    }

    private var repeatIconName: String {
        switch appState.currentTrack.repeatMode {
        case "ONE": return "repeat.1"
        case "ALL": return "repeat"
        default: return "repeat"
        }
    }

    private func liveWaveformBars(isPlaying: Bool) -> some View {
        TimelineView(.animation(minimumInterval: 0.04)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let phases: [Double] = [0.0, 1.4, 2.8, 4.2]

            HStack(spacing: 2.5) {
                ForEach(0..<4, id: \.self) { i in
                    let phase = phases[i]
                    let barHeight: CGFloat = isPlaying
                        ? max(3.0, min(16.0, 3.0 + 13.0 * abs(sin(time * 5.5 + phase))))
                        : 3.0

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

