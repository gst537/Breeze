import SwiftUI

public struct MiniPlayerView: View {
    @ObservedObject var appState: AppState
    @State private var showLyrics: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Main Player Tile (110pt)
            ZStack {
                if !appState.currentTrack.title.isEmpty {
                    activePlayerContent
                } else {
                    idlePlayerContent
                }
            }
            .frame(height: 110)

            // Optional Expandable Synced Lyrics Drawer
            if showLyrics && !appState.currentTrack.title.isEmpty {
                Divider()
                    .opacity(0.18)

                LyricsStageView(appState: appState, compact: true)
                    .frame(height: 220)
                    .transition(.opacity)
            }
        }
        .frame(width: 330, height: showLyrics ? 340 : 110)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.18), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: showLyrics)
    }

    private var activePlayerContent: some View {
        HStack(spacing: 12) {
            ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 76)

            VStack(alignment: .leading, spacing: 4) {
                // Header: Title & Like Button
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(appState.currentTrack.title)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .foregroundColor(.primary)
                            .tracking(-0.2)

                        Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(action: {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                            appState.toggleLike()
                        }
                    }) {
                        Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .secondary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help(appState.currentTrack.likeStatus == "LIKE" ? "Unlike" : "Like")
                }

                // Interactive Scrubber
                ScrubberView(
                    currentTime: appState.currentTrack.currentTime,
                    duration: appState.currentTrack.duration,
                    onSeek: { seconds in
                        appState.seek(to: seconds)
                    }
                )

                // Controls Row
                HStack(spacing: 14) {
                    Spacer()

                    Button(action: {
                        appState.previous()
                    }) {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.primary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Previous Track (⌥⌘←)")

                    Button(action: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.68)) {
                            appState.togglePlay()
                        }
                    }) {
                        ZStack {
                            Circle()
                                .fill(crimsonGradient)
                                .frame(width: 26, height: 26)
                                .shadow(color: crimson.opacity(0.35), radius: 4, x: 0, y: 1.5)

                            Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                                .offset(x: appState.currentTrack.isPlaying ? 0 : 0.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(appState.currentTrack.isPlaying ? "Pause (⌥⌘Space)" : "Play (⌥⌘Space)")

                    Button(action: {
                        appState.next()
                    }) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.primary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Next Track (⌥⌘→)")

                    Spacer()

                    // Lyrics Toggle Button
                    Button(action: {
                        showLyrics.toggle()
                        MiniPlayerWindowController.shared.setLyricsExpanded(showLyrics)
                    }) {
                        Image(systemName: "quote.bubble.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(showLyrics ? crimson : .secondary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Toggle Synchronized Lyrics Drawer")

                    // Open Full App Button
                    Button(action: {
                        appState.showPlayerWindow()
                    }) {
                        Image(systemName: "arrow.up.forward.app")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(.plain)
                    .help("Open Full Player Window")
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var idlePlayerContent: some View {
        HStack(spacing: 12) {
            ArtworkImageView(urlString: "", size: 76)

            VStack(alignment: .leading, spacing: 5) {
                Text("YouTube Music")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)
                    .tracking(-0.2)

                Text("No track playing")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Button(action: {
                    appState.showPlayerWindow()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.forward.app")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Open Player")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(crimsonGradient)
                    .clipShape(Capsule())
                    .shadow(color: crimson.opacity(0.3), radius: 4, x: 0, y: 1.5)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
