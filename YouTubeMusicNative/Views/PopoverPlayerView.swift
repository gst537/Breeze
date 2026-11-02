import SwiftUI

public struct PopoverPlayerView: View {
    @ObservedObject var appState: AppState

    @State private var volume: Double = 1.0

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
                .opacity(0.3)

            // Footer / Shortcuts & Actions
            footerView
        }
        .padding(16)
        .frame(width: 320)
        .background(.ultraThinMaterial)
        .onReceive(appState.$currentTrack) { track in
            if abs(volume - track.volume) > 0.05 {
                volume = track.volume
            }
        }
    }

    // MARK: - Subviews
    private var headerView: some View {
        HStack {
            Circle()
                .fill(Color.green)
                .frame(width: 8, height: 8)
                .shadow(color: Color.green.opacity(0.5), radius: 3)

            Text("YouTube Music")
                .font(.system(size: 13, weight: .bold))

            Spacer()

            Button(action: {
                MiniPlayerWindowController.shared.toggle()
            }) {
                HStack(spacing: 3) {
                    Image(systemName: "pip.enter")
                        .font(.system(size: 11))
                    Text("Mini")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Toggle Mini Player (⌥⌘M)")

            Button(action: {
                appState.showPlayerWindow()
            }) {
                HStack(spacing: 3) {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 11))
                    Text("Window")
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .help("Open Full Player Window")
        }
    }

    private var trackDetailsView: some View {
        HStack(spacing: 12) {
            ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 76)

            VStack(alignment: .leading, spacing: 4) {
                Text(appState.currentTrack.title)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(2)
                    .foregroundColor(.primary)

                Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                    .foregroundColor(.secondary)

                if !appState.currentTrack.album.isEmpty {
                    Text(appState.currentTrack.album)
                        .font(.system(size: 10, weight: .regular))
                        .lineLimit(1)
                        .foregroundColor(.secondary.opacity(0.8))
                }
            }

            Spacer()

            Button(action: {
                appState.toggleLike()
            }) {
                Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                    .font(.system(size: 18))
                    .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? .red : .secondary)
            }
            .buttonStyle(.plain)
            .help(appState.currentTrack.likeStatus == "LIKE" ? "Unlike" : "Like")
        }
    }

    private var controlsView: some View {
        HStack(spacing: 20) {
            // Shuffle Button
            Button(action: {
                appState.toggleShuffle()
            }) {
                Image(systemName: "shuffle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(appState.currentTrack.isShuffled ? .red : .secondary)
            }
            .buttonStyle(.plain)
            .help("Toggle Shuffle")

            // Previous Button
            Button(action: {
                appState.previous()
            }) {
                Image(systemName: "backward.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
            }
            .buttonStyle(.plain)
            .help("Previous Track")

            // Play / Pause Button
            Button(action: {
                appState.togglePlay()
            }) {
                ZStack {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 44, height: 44)
                        .shadow(color: Color.red.opacity(0.4), radius: 6, x: 0, y: 3)

                    Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .offset(x: appState.currentTrack.isPlaying ? 0 : 1)
                }
            }
            .buttonStyle(.plain)
            .help(appState.currentTrack.isPlaying ? "Pause" : "Play")

            // Next Button
            Button(action: {
                appState.next()
            }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
            }
            .buttonStyle(.plain)
            .help("Next Track")

            // Repeat Button
            Button(action: {
                appState.toggleRepeat()
            }) {
                Image(systemName: appState.currentTrack.repeatMode == "ONE" ? "repeat.1" : "repeat")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(appState.currentTrack.repeatMode == "NONE" ? .secondary : .red)
            }
            .buttonStyle(.plain)
            .help("Repeat: \(appState.currentTrack.repeatMode)")
        }
        .padding(.vertical, 4)
    }

    private var volumeView: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill")
                .font(.system(size: 10))
                .foregroundColor(.secondary)

            Slider(value: $volume, in: 0...1) { editing in
                if !editing {
                    appState.setVolume(volume)
                }
            }
            .accentColor(.red)

            Image(systemName: "speaker.wave.3.fill")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
    }

    private var idlePlayerView: some View {
        VStack(spacing: 10) {
            Image(systemName: "music.note.tv")
                .font(.system(size: 34))
                .foregroundColor(.red.opacity(0.8))
                .padding(.top, 6)

            Text("Ready to Play")
                .font(.system(size: 13, weight: .semibold))

            Text("Open the player window to browse music or log in to your account.")
                .font(.system(size: 11))
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 10)

            Button("Open Player Window") {
                appState.showPlayerWindow()
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .controlSize(.small)
            .padding(.top, 4)
        }
        .padding(.vertical, 8)
    }

    private var footerView: some View {
        HStack {
            Text("⌥⌘Space Play • ⌥⌘→ Next")
                .font(.system(size: 10))
                .foregroundColor(.secondary.opacity(0.8))

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .font(.system(size: 11))
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
    }
}
