import SwiftUI
import AppKit

public struct AppleMusicFullscreenStageView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var lyricsManager = LyricsManager.shared
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    let onDismiss: () -> Void

    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
    @State private var pendingSeekTime: TimeInterval? = nil

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init(appState: AppState = .shared, onDismiss: @escaping () -> Void = {}) {
        self.appState = appState
        self.onDismiss = onDismiss
    }

    public var body: some View {
        ZStack {
            // Layer 0: Fluid Aurora Dynamic Background Mesh
            FluidAuroraMeshView(isPlaying: appState.currentTrack.isPlaying)
                .ignoresSafeArea()

            // Layer 1: Split Apple Music Layout (Artwork Left, Lyrics Right)
            HStack(spacing: 48) {
                // Left Column: Artwork, Title, Transport Controls & Scrubber
                leftArtworkAndTransportSection
                    .frame(maxWidth: 480)

                // Right Column: Auto-scrolling Synced Lyrics
                rightSynchronizedLyricsSection
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 56)
            .padding(.vertical, 40)

            // Layer 2: Top Floating Dismiss & Utility Header
            VStack {
                HStack {
                    Button(action: onDismiss) {
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                    .help("Exit Fullscreen Stage (Esc)")

                    Spacer()

                    Button(action: {
                        DynamicIslandWindowController.shared.toggle()
                    }) {
                        Image(systemName: "capsule.portrait")
                            .font(.system(size: 15))
                            .foregroundColor(.white.opacity(0.75))
                            .padding(8)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Dynamic Island (⌥⌘I)")
                }
                .padding(.horizontal, 28)
                .padding(.top, 24)

                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            lyricsManager.updateCurrentTime(appState.currentTrack.currentTime)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
        .onReceive(appState.$currentTrack) { track in
            lyricsManager.updateCurrentTime(track.currentTime)
        }
        .onChangeCompat(of: appState.currentTrack.title) { _, _ in
            pendingSeekTime = nil
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
    }

    // MARK: - Left: Artwork, Track Info & Playback Controls
    private var leftArtworkAndTransportSection: some View {
        VStack(spacing: 24) {
            Spacer()

            // 1:1 Large Square Artwork with Ambient Glow
            ZStack {
                // Ambient colorful bloom behind artwork
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(colorExtractor.primaryColor.opacity(0.45))
                    .blur(radius: 36)
                    .frame(width: 340, height: 340)

                if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                    AsyncImage(url: url) { phase in
                        if let img = phase.image {
                            img
                                .resizable()
                                .aspectRatio(1, contentMode: .fill)
                        } else {
                            largeArtworkPlaceholder
                        }
                    }
                } else {
                    largeArtworkPlaceholder
                }
            }
            .frame(width: 360, height: 360)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(0.55), radius: 24, x: 0, y: 12)

            // Title & Artist
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(appState.currentTrack.title.isEmpty ? "No Track Playing" : appState.currentTrack.title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Spacer()

                    // Like Button
                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                            appState.toggleLike()
                        }
                    }) {
                        Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .white.opacity(0.65))
                    }
                    .buttonStyle(.plain)
                    .help("Like Track")
                }

                Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white.opacity(0.70))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Scrubber Bar
            scrubberBarSection

            // Transport Controls (Shuffle, Prev, Big Play, Next, Repeat)
            HStack(spacing: 28) {
                Button(action: { appState.toggleShuffle() }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(appState.currentTrack.isShuffled ? crimson : .white.opacity(0.65))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: { appState.previous() }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

                // Play / Pause Glass Circle
                Button(action: {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.68)) {
                        appState.togglePlay()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 48, height: 48)
                            .shadow(color: Color.black.opacity(0.35), radius: 8, x: 0, y: 4)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.black)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1.5)
                    }
                }
                .buttonStyle(.plain)

                Button(action: { appState.next() }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: { appState.toggleRepeat() }) {
                    Image(systemName: appState.currentTrack.repeatMode == "ONE" ? "repeat.1" : "repeat")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .white.opacity(0.65))
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)

            Spacer()
        }
    }

    private var largeArtworkPlaceholder: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(Color.white.opacity(0.10))
            .overlay(
                Image(systemName: "music.note")
                    .font(.system(size: 64))
                    .foregroundColor(.white.opacity(0.35))
            )
    }

    private var scrubberBarSection: some View {
        let total = max(appState.currentTrack.duration, 1.0)
        let current: TimeInterval = {
            if isScrubbing {
                return scrubTime
            }
            if let pending = pendingSeekTime {
                if abs(appState.currentTrack.currentTime - pending) <= 1.0 {
                    DispatchQueue.main.async {
                        pendingSeekTime = nil
                    }
                    return appState.currentTrack.currentTime
                }
                return pending
            }
            return appState.currentTrack.currentTime
        }()

        return VStack(spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                let progress = min(max(current / total, 0.0), 1.0)

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.20))
                        .frame(height: 5)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [colorExtractor.primaryColor, colorExtractor.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(width * progress, 5), height: 5)
                }
                .frame(height: 14)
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
                            let target = (clamped / width) * total
                            scrubTime = target
                            pendingSeekTime = target
                            appState.seek(to: target)
                            isScrubbing = false

                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                if pendingSeekTime == target {
                                    pendingSeekTime = nil
                                }
                            }
                        }
                )
            }
            .frame(height: 14)

            HStack {
                Text(formatTime(current))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                Text("-\(formatTime(max(total - current, 0)))")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }

    // MARK: - Right: Karaoke Synced Lyrics & Fallback
    private var rightSynchronizedLyricsSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            if lyricsManager.isLoading && lyricsManager.lines.isEmpty && lyricsManager.rawPlainText.isEmpty {
                VStack(spacing: 16) {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.3)
                    Text("Syncing live lyrics…")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !lyricsManager.lines.isEmpty {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 28) {
                            ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                                let isActive = index == lyricsManager.activeLineIndex
                                Text(line.text.isEmpty ? "♪" : line.text)
                                    .font(.system(size: isActive ? 28 : 20, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.35))
                                    .scaleEffect(isActive ? 1.05 : 1.0, anchor: .leading)
                                    .blur(radius: isActive ? 0 : 0.3)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isActive)
                                    .id(line.id)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        appState.seek(to: line.startTime)
                                    }
                            }
                        }
                        .padding(.vertical, 80)
                        .padding(.horizontal, 20)
                    }
                    .onChangeCompat(of: lyricsManager.activeLineIndex) { _, newIndex in
                        guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                        let lineId = lyricsManager.lines[idx].id
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            proxy.scrollTo(lineId, anchor: .center)
                        }
                    }
                }
            } else if !lyricsManager.rawPlainText.isEmpty {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("PLAIN LYRICS")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.45))
                            .tracking(1.5)

                        Text(lyricsManager.rawPlainText)
                            .font(.system(size: 20, weight: .regular, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                            .lineSpacing(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 80)
                    .padding(.horizontal, 24)
                }
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 48))
                        .foregroundColor(.white.opacity(0.25))
                    Text("No Lyrics Available")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Lyrics will automatically stream for supported tracks.")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.4))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN && !seconds.isInfinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
