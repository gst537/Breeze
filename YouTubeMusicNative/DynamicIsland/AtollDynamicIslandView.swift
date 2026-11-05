import SwiftUI
import AppKit

public struct AtollDynamicIslandView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    public let geometry: NotchGeometry
    public let mode: IslandMode
    public let onToggleExpand: () -> Void

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Initializers

    /// Primary 3-tier initializer
    public init(
        appState: AppState = .shared,
        geometry: NotchGeometry = NotchGeometry(),
        mode: IslandMode = .compact,
        onToggleExpand: @escaping () -> Void = {}
    ) {
        self.appState = appState
        self.geometry = geometry
        self.mode = mode
        self.onToggleExpand = onToggleExpand
    }

    /// Backward-compatible initializer for Milestone 8 & existing callers
    public init(
        appState: AppState = .shared,
        geometry: NotchGeometry = NotchGeometry(),
        isExpanded: Bool,
        onToggleExpand: @escaping () -> Void = {}
    ) {
        self.init(
            appState: appState,
            geometry: geometry,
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
                compactView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            case .medium:
                mediumView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.97)),
                        removal: .opacity.combined(with: .scale(scale: 0.97))
                    ))
            case .expanded:
                expandedView
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .scale(scale: 0.95)),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
            }
        }
        .frame(
            width: geometry.width(for: mode),
            height: geometry.height(for: mode)
        )
        .background(
            ZStack {
                notchShapeForMode
                    .fill(.ultraThinMaterial)

                notchShapeForMode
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
            notchShapeForMode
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
            color: shadowColorForMode,
            radius: shadowRadiusForMode,
            x: 0,
            y: shadowYOffsetForMode
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onToggleExpand()
        }
        .animation(.spring(response: 0.36, dampingFraction: 0.78, blendDuration: 0), value: mode)
    }

    private var isAttachedToNotch: Bool {
        mode == .compact && geometry.hasPhysicalNotch
    }

    private var notchShapeForMode: NotchShape {
        NotchShape(
            shoulderRadius: isAttachedToNotch ? 10.0 : 0.0,
            bottomCornerRadius: cornerRadiusForMode,
            isAttached: isAttachedToNotch
        )
    }

    // MARK: - 1. Compact Tier (Adaptive Notch vs Non-Notch)

    @ViewBuilder
    private var compactView: some View {
        if geometry.hasPhysicalNotch {
            collapsedNotchWings
        } else {
            collapsedNonNotchPill
        }
    }

    /// Notch Screen: Dual-Wing Ears Flanking Hardware Notch Spacer
    private var collapsedNotchWings: some View {
        HStack(spacing: 0) {
            // Left Wing: Mini Album Art + Mini Title/Note
            HStack(spacing: 6) {
                ArtworkImageView(
                    urlString: appState.currentTrack.artworkUrl,
                    size: 20,
                    showAmbientGlow: false
                )

                Text(appState.currentTrack.title.isEmpty ? "YT Music" : appState.currentTrack.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            .frame(width: 86, alignment: .leading)
            .padding(.leading, 8)

            // Center: Black Hardware Notch Spacer
            Spacer()
                .frame(width: geometry.notchWidth)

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
    }

    /// Non-Notch Screen: Unified, Centered Sleek Capsule Pill (210x32pt, No Center Spacer)
    private var collapsedNonNotchPill: some View {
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

            liveNeonWaveform(isPlaying: appState.currentTrack.isPlaying)

            Text(formatCompactTime(appState.currentTrack.currentTime))
                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.75))
        }
        .padding(.horizontal, 8)
        .frame(width: geometry.nonNotchCompactWidth, height: geometry.nonNotchCompactHeight)
    }

    // MARK: - 2. Medium Tier (320 x 58 pt, Hover Glance Preview)

    private var mediumView: some View {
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
                // Play / Pause Circle Button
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
                .help("Play / Pause (⌥⌘Space)")

                // Skip Next Button
                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.plain)
                .help("Next Track (⌥⌘→)")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: geometry.mediumWidth, height: geometry.mediumHeight)
    }

    // MARK: - 3. Expanded Tier (380 x 150 pt, Full Interactive Stage)

    private var expandedView: some View {
        VStack(spacing: 12) {
            // Header Row: Glowing High-Res Art + Metadata + Like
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

            // Middle Row: Reused ScrubberView
            ScrubberView(
                currentTime: appState.currentTrack.currentTime,
                duration: max(appState.currentTrack.duration, 1.0),
                onSeek: { targetTime in
                    appState.seek(to: targetTime)
                }
            )
            .frame(height: 24)

            // Bottom Row: Complete Transport Controls (Shuffle, Prev, Play/Pause, Next, Repeat)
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

    // MARK: - Styling Helpers

    private var cornerRadiusForMode: CGFloat {
        switch mode {
        case .compact: return 16
        case .medium: return 20
        case .expanded: return 24
        }
    }

    private var backgroundColorForMode: Color {
        switch mode {
        case .compact:
            // Match black hardware bezel seamlessly on notch screens; deep obsidian glass on non-notch
            return geometry.hasPhysicalNotch ? Color.black : Color(red: 0.05, green: 0.05, blue: 0.07).opacity(0.96)
        case .medium, .expanded:
            return Color(red: 0.05, green: 0.05, blue: 0.07).opacity(0.96)
        }
    }

    private var borderColorForMode: LinearGradient {
        switch mode {
        case .compact:
            if geometry.hasPhysicalNotch {
                return LinearGradient(colors: [.clear], startPoint: .top, endPoint: .bottom)
            } else {
                return LinearGradient(
                    colors: [Color.white.opacity(0.20), Color.white.opacity(0.06)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        case .medium, .expanded:
            return LinearGradient(
                colors: [Color.white.opacity(0.18), Color.white.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var borderWidthForMode: CGFloat {
        if mode == .compact && geometry.hasPhysicalNotch {
            return 0
        }
        return 0.75
    }

    private var shadowColorForMode: Color {
        switch mode {
        case .compact:
            return geometry.hasPhysicalNotch ? .clear : Color.black.opacity(0.40)
        case .medium:
            return Color.black.opacity(0.50)
        case .expanded:
            return Color.black.opacity(0.60)
        }
    }

    private var shadowRadiusForMode: CGFloat {
        switch mode {
        case .compact: return geometry.hasPhysicalNotch ? 0 : 8
        case .medium: return 16
        case .expanded: return 24
        }
    }

    private var shadowYOffsetForMode: CGFloat {
        switch mode {
        case .compact: return geometry.hasPhysicalNotch ? 0 : 3
        case .medium: return 6
        case .expanded: return 10
        }
    }

    // MARK: - Live Equalizer & Time Formatting

    private func liveNeonWaveform(isPlaying: Bool) -> some View {
        TimelineView(.animation(minimumInterval: 0.04)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let phases: [Double] = [0.0, 1.4, 2.8, 4.2]

            HStack(spacing: 2) {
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
                        .frame(width: 2.5, height: barHeight)
                }
            }
            .frame(width: 18, height: 16)
        }
    }

    private func formatCompactTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
