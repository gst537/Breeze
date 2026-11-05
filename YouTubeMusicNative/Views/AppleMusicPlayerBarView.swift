import SwiftUI
import AppKit

public struct AppleMusicPlayerBarView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
    @State private var isHoveringArt: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        HStack(spacing: 18) {
            // MARK: - Left: Artwork & Metadata & Mini-EQ
            leftMetadataSection
                .frame(width: 270, alignment: .leading)

            Spacer(minLength: 12)

            // MARK: - Center: Complete Transport & Liquid Scrubber
            centerPlaybackControls
                .frame(maxWidth: 520)

            Spacer(minLength: 12)

            // MARK: - Right: Volume & Utilities
            rightUtilitiesSection
                .frame(width: 250, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .frame(height: 68)
        .background(
            ZStack {
                // Floating ultra-thin liquid glass capsule
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.07, green: 0.07, blue: 0.09).opacity(0.82))
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                // Subtle illuminated hairline border
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.06),
                                colorExtractor.primaryColor.opacity(0.20)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.45), radius: 18, x: 0, y: 8)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    // MARK: - 1. Left Metadata Section
    private var leftMetadataSection: some View {
        HStack(spacing: 12) {
            // High-res Thumbnail & Info (Clickable to open Extended Player)
            Button(action: {
                HapticsManager.shared.buttonClick()
                appState.toggleExtendedPlayer()
            }) {
                HStack(spacing: 12) {
                    ZStack {
                        if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                if let img = phase.image {
                                    img
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } else {
                                    placeholderArtwork
                                }
                            }
                        } else {
                            placeholderArtwork
                        }
                    }
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .scaleEffect(isHoveringArt ? 1.05 : 1.0)
                    .shadow(color: colorExtractor.primaryColor.opacity(0.35), radius: isHoveringArt ? 8 : 4, x: 0, y: 2)
                    .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHoveringArt)
                    .onHover { isHoveringArt = $0 }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(appState.currentTrack.title.isEmpty ? "Not Playing" : appState.currentTrack.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)

                            if appState.currentTrack.isPlaying {
                                MiniEqualizerView(isPlaying: true, tintColor: colorExtractor.primaryColor)
                            }
                        }

                        Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundColor(.white.opacity(0.65))
                            .lineLimit(1)
                    }
                }
            }
            .buttonStyle(.plain)
            .help("Open Extended Now Playing Player (⇧⌘E)")

            // Like / Favorite Button
            Button(action: {
                HapticsManager.shared.buttonClick()
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                    appState.toggleLike()
                }
            }) {
                Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .white.opacity(0.55))
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .help("Like Track")
        }
    }

    private var placeholderArtwork: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.white.opacity(0.08))
            .overlay(
                Image(systemName: "music.note")
                    .font(.system(size: 17))
                    .foregroundColor(.white.opacity(0.4))
            )
    }

    // MARK: - 2. Center Transport & Scrubber
    private var centerPlaybackControls: some View {
        VStack(spacing: 5) {
            // Transport buttons (Shuffle, Prev, Play/Pause, Next, Repeat)
            HStack(spacing: 18) {
                // Shuffle
                Button(action: {
                    HapticsManager.shared.buttonClick()
                    appState.toggleShuffle()
                }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(appState.currentTrack.isShuffled ? crimson : .white.opacity(0.65))
                }
                .buttonStyle(.plain)
                .help("Shuffle")

                // Previous
                Button(action: {
                    HapticsManager.shared.trackSkip()
                    appState.previous()
                }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 13.5))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
                .help("Previous Track (⌥⌘←)")

                // Play / Pause Circle Button
                Button(action: {
                    HapticsManager.shared.playPause()
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.68)) {
                        appState.togglePlay()
                    }
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 32, height: 32)
                            .shadow(color: Color.black.opacity(0.35), radius: 5, x: 0, y: 2)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.black)
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)
                .help("Play / Pause (⌥⌘Space)")

                // Next
                Button(action: {
                    HapticsManager.shared.trackSkip()
                    appState.next()
                }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13.5))
                        .foregroundColor(.white.opacity(0.9))
                }
                .buttonStyle(.plain)
                .help("Next Track (⌥⌘→)")

                // Repeat
                Button(action: {
                    HapticsManager.shared.buttonClick()
                    appState.toggleRepeat()
                }) {
                    Image(systemName: repeatIconName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .white.opacity(0.65))
                }
                .buttonStyle(.plain)
                .help("Repeat")
            }

            // Liquid Scrubber Section
            HStack(spacing: 8) {
                let total = max(appState.currentTrack.duration, 1.0)
                let current = isScrubbing ? scrubTime : appState.currentTrack.currentTime

                Text(formatTime(current))
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.55))
                    .frame(width: 34, alignment: .trailing)

                // Drag Scrubber Bar
                GeometryReader { geo in
                    let width = geo.size.width
                    let progress = min(max(current / total, 0.0), 1.0)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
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
                                HapticsManager.shared.seekScrub()
                            }
                            .onEnded { val in
                                let clamped = min(max(val.location.x, 0), width)
                                appState.seek(to: (clamped / width) * total)
                                isScrubbing = false
                            }
                    )
                }
                .frame(height: 10)

                Text("-\(formatTime(max(total - current, 0)))")
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.55))
                    .frame(width: 38, alignment: .leading)
            }
        }
    }

    private var repeatIconName: String {
        switch appState.currentTrack.repeatMode {
        case "ONE": return "repeat.1"
        case "ALL": return "repeat"
        default: return "repeat"
        }
    }

    // MARK: - 3. Right Utilities Section (Volume & Lyrics Drawer)
    private var rightUtilitiesSection: some View {
        HStack(spacing: 12) {
            // Expand to Extended Now Playing Stage
            Button(action: {
                HapticsManager.shared.buttonClick()
                appState.toggleExtendedPlayer()
            }) {
                Image(systemName: "chevron.up")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(appState.isExtendedPlayerPresented ? crimson : .white.opacity(0.75))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Expand Extended Player Stage (⇧⌘E)")

            // Lyrics Button
            Button(action: {
                HapticsManager.shared.buttonClick()
                appState.toggleLyricsDrawer()
            }) {
                Image(systemName: appState.isLyricsDrawerPresented ? "quote.bubble.fill" : "quote.bubble")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(appState.isLyricsDrawerPresented ? crimson : .white.opacity(0.75))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Live Synced Lyrics")

            // Fullscreen Now Playing Stage Button
            Button(action: {
                HapticsManager.shared.buttonClick()
                appState.toggleFullscreenStage()
            }) {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Apple Music Fullscreen Stage (⌘F)")

            // Dynamic Island Toggle
            Button(action: {
                HapticsManager.shared.buttonClick()
                DynamicIslandWindowController.shared.toggle()
            }) {
                Image(systemName: "capsule.portrait")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Toggle Dynamic Island (⌥⌘I)")

            // Volume Slider with Gesture Support
            HStack(spacing: 5) {
                Button(action: {
                    let newVol = appState.currentTrack.volume > 0 ? 0.0 : 0.8
                    appState.setVolume(newVol)
                    HapticsManager.shared.buttonClick()
                }) {
                    Image(systemName: appState.currentTrack.volume > 0.5 ? "speaker.wave.3.fill" : (appState.currentTrack.volume > 0 ? "speaker.wave.1.fill" : "speaker.slash.fill"))
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                }
                .buttonStyle(.plain)

                GeometryReader { geo in
                    let width = geo.size.width
                    let vol = appState.currentTrack.volume

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.18))
                            .frame(height: 3.5)

                        Capsule()
                            .fill(Color.white.opacity(0.85))
                            .frame(width: max(width * CGFloat(vol), 3.5), height: 3.5)
                    }
                    .frame(height: 10)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                let clamped = min(max(val.location.x, 0), width)
                                appState.setVolume(Double(clamped / width))
                            }
                    )
                }
                .frame(width: 76, height: 10)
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
