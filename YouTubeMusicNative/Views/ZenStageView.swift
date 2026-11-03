import SwiftUI
import AppKit

public enum ZenStageTab: String, CaseIterable, Identifiable {
    case coverArt = "Artwork"
    case lyrics = "Lyrics"
    case visualizer = "Visualizer"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .coverArt: return "opticaldisc"
        case .lyrics: return "quote.bubble.fill"
        case .visualizer: return "waveform"
        }
    }
}

public struct ZenStageView: View {
    @ObservedObject var appState: AppState

    @State private var selectedTab: ZenStageTab = .coverArt
    @State private var volume: Double = 1.0
    @State private var isControlsDimmed: Bool = false
    @State private var lastMoveTime: Date = Date()

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public init(appState: AppState = .shared) {
        self.appState = appState
        _volume = State(initialValue: appState.currentTrack.volume)
    }

    public var body: some View {
        ZStack {
            // Ambient dynamic backdrop
            ambientBackdropView

            VStack(spacing: 0) {
                // Top Navigation Bar
                topBarView
                    .opacity(isControlsDimmed ? 0.2 : 1.0)

                Spacer()

                if !appState.currentTrack.title.isEmpty {
                    switch selectedTab {
                    case .coverArt:
                        activePlaybackStage
                            .transition(.opacity)
                    case .lyrics:
                        LyricsStageView(appState: appState)
                            .transition(.opacity)
                    case .visualizer:
                        AuroraVisualizerView(appState: appState)
                            .transition(.opacity)
                    }
                } else {
                    idleStageView
                }

                Spacer()

                // Footer keyboard hints
                footerView
                    .opacity(isControlsDimmed ? 0.15 : 0.8)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.03, green: 0.03, blue: 0.04))
        .onReceive(appState.$currentTrack) { track in
            if abs(volume - track.volume) > 0.05 {
                volume = track.volume
            }
        }
        .onContinuousHover { phase in
            wakeControls()
        }
    }

    // MARK: - Ambient Backdrop
    private var ambientBackdropView: some View {
        ZStack {
            if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .blur(radius: 80)
                            .scaleEffect(1.3)
                            .opacity(0.24)
                    }
                }
            }

            // Vignette gradient overlay
            RadialGradient(
                gradient: Gradient(colors: [Color.clear, Color.black.opacity(0.85)]),
                center: .center,
                startRadius: 200,
                endRadius: 700
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Top Navigation Bar
    private var topBarView: some View {
        HStack(spacing: 12) {
            // Zen badge
            HStack(spacing: 6) {
                Circle()
                    .fill(appState.isConnected ? Color.green : Color.secondary)
                    .frame(width: 7, height: 7)
                    .shadow(color: appState.isConnected ? Color.green.opacity(0.6) : Color.clear, radius: 4)

                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(crimson)

                Text("Zen Mode")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color.white.opacity(0.06)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5))

            Spacer()

            // Stage Mode Switcher (Artwork / Lyrics / Visualizer)
            HStack(spacing: 3) {
                ForEach(ZenStageTab.allCases) { tab in
                    Button(action: {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                            selectedTab = tab
                        }
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(tab.rawValue)
                                .font(.system(size: 11.5, weight: selectedTab == tab ? .semibold : .medium))
                        }
                        .foregroundColor(selectedTab == tab ? .white : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(
                            selectedTab == tab
                                ? Capsule().fill(Color.white.opacity(0.15))
                                : Capsule().fill(Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(Color.white.opacity(0.06)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.1), lineWidth: 0.5))

            Spacer()

            // Quick Search Button
            ZenPillButton(icon: "magnifyingglass", title: "Search", shortcut: "⌘K") {
                appState.toggleQuickSearch()
            }
            .help("Quick Search (⌘K / ⌥⌘F)")

            // Browse Toggle
            ZenPillButton(icon: "rectangle.stack", title: "Browse Catalog", shortcut: "⌘D") {
                appState.toggleZenMode()
            }
            .help("Toggle between Zen Stage and Web Browse (⌘D)")

            // Mini Player Button
            ZenPillButton(icon: "pip.enter", title: "Mini Player", shortcut: "⌥⌘M") {
                MiniPlayerWindowController.shared.toggle()
            }
            .help("Toggle Mini Player (⌥⌘M)")
        }
        .padding(.top, 4)
    }

    // MARK: - Active Playback Stage
    private var activePlaybackStage: some View {
        VStack(spacing: 24) {
            // Hero Artwork Presentation
            heroArtworkView

            // Track Details & Like
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    Text(appState.currentTrack.title)
                        .font(.system(size: 22, weight: .bold))
                        .lineLimit(1)
                        .foregroundColor(.primary)
                        .tracking(-0.3)

                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                            appState.toggleLike()
                        }
                    }) {
                        Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .secondary)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .help(appState.currentTrack.likeStatus == "LIKE" ? "Unlike" : "Like")
                }

                Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                if !appState.currentTrack.album.isEmpty {
                    Text(appState.currentTrack.album)
                        .font(.system(size: 12.5, weight: .regular))
                        .foregroundColor(.secondary.opacity(0.75))
                        .lineLimit(1)
                }
            }

            // Interactive Scrubber
            VStack(spacing: 16) {
                ScrubberView(
                    currentTime: appState.currentTrack.currentTime,
                    duration: appState.currentTrack.duration,
                    onSeek: { seconds in
                        appState.seek(to: seconds)
                    }
                )
                .frame(maxWidth: 480)

                // Hero Controls
                heroControlsView

                // Volume Bar
                volumeBarView
            }
            .opacity(isControlsDimmed ? 0.25 : 1.0)
        }
    }

    // MARK: - Hero Artwork
    private var heroArtworkView: some View {
        ZStack {
            // Ambient backlight glow
            if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .aspectRatio(1, contentMode: .fit)
                            .frame(width: 280, height: 280)
                            .blur(radius: 28)
                            .opacity(0.48)
                            .offset(y: 12)
                    }
                }
            }

            // Foreground Artwork
            ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 280)
                .shadow(color: Color.black.opacity(0.4), radius: 20, x: 0, y: 10)
        }
        .frame(width: 280, height: 280)
    }

    // MARK: - Hero Controls
    private var heroControlsView: some View {
        HStack(spacing: 28) {
            // Shuffle
            Button(action: {
                appState.toggleShuffle()
            }) {
                Image(systemName: "shuffle")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(appState.currentTrack.isShuffled ? crimson : .secondary)
                    .frame(width: 34, height: 34)
                    .background(appState.currentTrack.isShuffled ? crimson.opacity(0.12) : Color.clear)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Toggle Shuffle")

            // Previous
            Button(action: {
                appState.previous()
            }) {
                Image(systemName: "backward.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.primary)
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .help("Previous Track (⌥⌘←)")

            // Play / Pause Hero Disc
            Button(action: {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
                    appState.togglePlay()
                }
            }) {
                ZStack {
                    Circle()
                        .fill(crimsonGradient)
                        .frame(width: 58, height: 58)
                        .shadow(color: crimson.opacity(0.45), radius: 10, x: 0, y: 4)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.4), Color.clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1
                                )
                        )

                    Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                        .offset(x: appState.currentTrack.isPlaying ? 0 : 1.5)
                }
            }
            .buttonStyle(.plain)
            .help(appState.currentTrack.isPlaying ? "Pause (⌥⌘Space)" : "Play (⌥⌘Space)")

            // Next
            Button(action: {
                appState.next()
            }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.primary)
                    .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .help("Next Track (⌥⌘→)")

            // Repeat
            Button(action: {
                appState.toggleRepeat()
            }) {
                Image(systemName: appState.currentTrack.repeatMode == "ONE" ? "repeat.1" : "repeat")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(appState.currentTrack.repeatMode == "NONE" ? .secondary : crimson)
                    .frame(width: 34, height: 34)
                    .background(appState.currentTrack.repeatMode != "NONE" ? crimson.opacity(0.12) : Color.clear)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Repeat Mode (\(appState.currentTrack.repeatMode))")
        }
    }

    // MARK: - Volume Bar
    private var volumeBarView: some View {
        HStack(spacing: 10) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Slider(value: $volume, in: 0...1) { editing in
                if !editing {
                    appState.setVolume(volume)
                }
            }
            .accentColor(crimson)
            .frame(width: 180)

            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.top, 2)
    }

    // MARK: - Idle Stage View
    private var idleStageView: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(crimson.opacity(0.12))
                    .frame(width: 90, height: 90)

                Image(systemName: "music.note")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundColor(crimson)
            }

            VStack(spacing: 6) {
                Text("Distraction-Free Zen Music")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.primary)

                Text("Search any track instantly with ⌘K, or open the catalog to choose a playlist.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
            }

            HStack(spacing: 14) {
                Button(action: {
                    appState.toggleQuickSearch()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Quick Search (⌘K)")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(crimsonGradient)
                    .clipShape(Capsule())
                    .shadow(color: crimson.opacity(0.35), radius: 6, x: 0, y: 2)
                }
                .buttonStyle(.plain)

                Button(action: {
                    appState.toggleZenMode()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Browse Catalog (⌘D)")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8.5)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 6)
        }
    }

    // MARK: - Footer
    private var footerView: some View {
        HStack {
            Text("⌘D Toggle Zen • ⌘K Quick Search • ⌥⌘M Mini Player • ⌥⌘Space Play/Pause")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary.opacity(0.7))

            Spacer()
        }
        .padding(.bottom, 2)
    }

    private func wakeControls() {
        if isControlsDimmed {
            withAnimation(.easeOut(duration: 0.2)) {
                isControlsDimmed = false
            }
        }
        lastMoveTime = Date()

        // Schedule idle check in 4.5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
            if Date().timeIntervalSince(self.lastMoveTime) >= 4.0 {
                withAnimation(.easeInOut(duration: 0.7)) {
                    self.isControlsDimmed = true
                }
            }
        }
    }
}

// MARK: - Helper Pill Button
private struct ZenPillButton: View {
    let icon: String
    let title: String
    let shortcut: String
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))

                Text(shortcut)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.08)))
            }
            .foregroundColor(isHovered ? .primary : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(Color.white.opacity(isHovered ? 0.12 : 0.05))
            )
            .overlay(
                Capsule().strokeBorder(Color.white.opacity(isHovered ? 0.18 : 0.08), lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }
}

