import SwiftUI

public struct MiniPlayerView: View {
    @ObservedObject var appState: AppState

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            if !appState.currentTrack.title.isEmpty {
                activePlayerContent
            } else {
                idlePlayerContent
            }
        }
        .frame(width: 330, height: 110)
        .background(.ultraThinMaterial)
    }

    private var activePlayerContent: some View {
        HStack(spacing: 12) {
            ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 74)

            VStack(alignment: .leading, spacing: 4) {
                // Header: Title & Like Button
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(appState.currentTrack.title)
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .foregroundColor(.primary)

                        Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                            .font(.system(size: 11))
                            .lineLimit(1)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(action: {
                        appState.toggleLike()
                    }) {
                        Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                            .font(.system(size: 13))
                            .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? .red : .secondary)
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
                HStack(spacing: 16) {
                    Spacer()

                    Button(action: {
                        appState.previous()
                    }) {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                    }
                    .buttonStyle(.plain)
                    .help("Previous Track")

                    Button(action: {
                        appState.togglePlay()
                    }) {
                        ZStack {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 24, height: 24)

                            Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                                .offset(x: appState.currentTrack.isPlaying ? 0 : 0.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .help(appState.currentTrack.isPlaying ? "Pause" : "Play")

                    Button(action: {
                        appState.next()
                    }) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 13))
                            .foregroundColor(.primary)
                    }
                    .buttonStyle(.plain)
                    .help("Next Track")

                    Spacer()

                    Button(action: {
                        appState.showPlayerWindow()
                    }) {
                        Image(systemName: "arrow.up.forward.app")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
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
            ArtworkImageView(urlString: "", size: 74)

            VStack(alignment: .leading, spacing: 6) {
                Text("YouTube Music")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.primary)

                Text("No track playing")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)

                Button("Open Player Window") {
                    appState.showPlayerWindow()
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .controlSize(.small)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
}
