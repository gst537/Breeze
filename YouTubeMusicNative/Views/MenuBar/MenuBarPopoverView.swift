import SwiftUI
import AppKit

public struct MenuBarPopoverView: View {
    @ObservedObject var appState: AppState

    @State private var volume: Double = 1.0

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
        VStack(spacing: 14) {
            // Header Bar
            headerView

            if !appState.currentTrack.title.isEmpty {
                // Track Info & Artwork
                trackDetailsView

                // Time Scrubber
                ScrubberView(
                    currentTime: appState.currentTrack.currentTime,
                    duration: appState.currentTrack.duration,
                    onSeek: { seconds in
                        appState.seek(to: seconds)
                    }
                )

                // Playback Control Buttons
                controlsView

                // Volume Slider
                volumeView
            } else {
                idlePlayerView
            }

            Divider()
                .opacity(0.2)

            // Footer / Shortcuts & Actions
            footerView
        }
        .padding(16)
        .frame(width: 320)
        .background(
            ZStack {
                Rectangle()
                    .fill(.ultraThinMaterial)
                LinearGradient(
                    colors: [
                        Color(red: 0.09, green: 0.09, blue: 0.12).opacity(0.85),
                        Color(red: 0.04, green: 0.04, blue: 0.06).opacity(0.95)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .onReceive(appState.$currentTrack) { track in
            if abs(volume - track.volume) > 0.05 {
                volume = track.volume
            }
        }
    }

    // MARK: - Header
    private var headerView: some View {
        HStack(spacing: 8) {
            // Glowing connection indicator
            Circle()
                .fill(appState.isConnected ? Color.green : Color.secondary.opacity(0.6))
                .frame(width: 7, height: 7)
                .shadow(color: appState.isConnected ? Color.green.opacity(0.6) : Color.clear, radius: 4)

            Text("YouTube Music")
                .font(.system(size: 13, weight: .bold))
                .tracking(-0.2)

            Spacer()

            MenuBarPillButton(icon: "pip.enter", label: "Mini") {
                MiniPlayerWindowController.shared.toggle()
            }
            .help("Toggle Mini Player (⌥⌘M)")

            MenuBarPillButton(icon: "arrow.up.forward.app", label: "Window") {
                appState.showPlayerWindow()
            }
            .help("Open Full Player Window")
        }
    }

    // MARK: - Track Details
    private var trackDetailsView: some View {
        HStack(spacing: 12) {
            ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 76)
                .shadow(color: Color.black.opacity(0.35), radius: 8, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 3) {
                Text(appState.currentTrack.title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)
                    .tracking(-0.2)

                Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .foregroundColor(.secondary)

                if !appState.currentTrack.album.isEmpty {
                    Text(appState.currentTrack.album)
                        .font(.system(size: 10.5, weight: .regular))
                        .lineLimit(1)
                        .foregroundColor(.secondary.opacity(0.75))
                }
            }

            Spacer()

            Button(action: {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                    appState.toggleLike()
                }
            }) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 32, height: 32)

                    Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .secondary)
                }
            }
            .buttonStyle(.plain)
            .help(appState.currentTrack.likeStatus == "LIKE" ? "Unlike" : "Like")
        }
    }

    // MARK: - Controls
    private var controlsView: some View {
        HStack(spacing: 20) {
            // Shuffle Button
            Button(action: {
                appState.toggleShuffle()
            }) {
                Image(systemName: "shuffle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(appState.currentTrack.isShuffled ? crimson : .secondary)
                    .frame(width: 28, height: 28)
                    .background(appState.currentTrack.isShuffled ? crimson.opacity(0.12) : Color.clear)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Toggle Shuffle")

            // Previous Button
            Button(action: {
                appState.previous()
            }) {
                Image(systemName: "backward.fill")
                    .font(.system(size: 15))
                    .foregroundColor(.primary)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .help("Previous Track (⌥⌘←)")

            // Hero Play / Pause Button
            Button(action: {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
                    appState.togglePlay()
                }
            }) {
                ZStack {
                    Circle()
                        .fill(crimsonGradient)
                        .frame(width: 46, height: 46)
                        .shadow(color: crimson.opacity(0.4), radius: 8, x: 0, y: 3)
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.35), Color.clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    ),
                                    lineWidth: 1
                                )
                        )

                    Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                }
            }
            .buttonStyle(.plain)
            .help(appState.currentTrack.isPlaying ? "Pause (⌥⌘Space)" : "Play (⌥⌘Space)")

            // Next Button
            Button(action: {
                appState.next()
            }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 15))
                    .foregroundColor(.primary)
                    .frame(width: 30, height: 30)
            }
            .buttonStyle(.plain)
            .help("Next Track (⌥⌘→)")

            // Repeat Button
            Button(action: {
                appState.toggleRepeat()
            }) {
                Image(systemName: appState.currentTrack.repeatMode == "ONE" ? "repeat.1" : "repeat")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(appState.currentTrack.repeatMode == "NONE" ? .secondary : crimson)
                    .frame(width: 28, height: 28)
                    .background(appState.currentTrack.repeatMode != "NONE" ? crimson.opacity(0.12) : Color.clear)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Repeat: \(appState.currentTrack.repeatMode)")
        }
        .padding(.vertical, 2)
    }

    // MARK: - Volume
    private var volumeView: some View {
        HStack(spacing: 9) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary.opacity(0.8))

            Slider(value: $volume, in: 0...1) { editing in
                if !editing {
                    appState.setVolume(volume)
                }
            }
            .accentColor(crimson)

            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary.opacity(0.8))
        }
    }

    // MARK: - Idle State
    private var idlePlayerView: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(crimson.opacity(0.12))
                    .frame(width: 56, height: 56)

                Image(systemName: "music.note")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(crimson)
            }
            .padding(.top, 4)

            VStack(spacing: 3) {
                Text("Ready to Play")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)

                Text("Open YouTube Music to browse your library and playlists.")
                    .font(.system(size: 11, weight: .regular))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 16)
            }

            Button(action: {
                appState.showPlayerWindow()
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Open Player")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(crimsonGradient)
                .clipShape(Capsule())
                .shadow(color: crimson.opacity(0.3), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(.vertical, 10)
    }

    // MARK: - Footer
    private var footerView: some View {
        HStack {
            Text("⌥⌘Space Play • ⌥⌘→ Next")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary.opacity(0.7))

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .font(.system(size: 11, weight: .medium))
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
    }
}

// MARK: - Reusable Frosted Pill Button
private struct MenuBarPillButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .medium))
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(isHovered ? .primary : .secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(
                Capsule()
                    .fill(Color.white.opacity(isHovered ? 0.12 : 0.05))
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(isHovered ? 0.16 : 0.08), lineWidth: 0.5)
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
