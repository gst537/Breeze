import SwiftUI

public struct StatusItemView: View {
    @ObservedObject var appState: AppState

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        HStack(spacing: 5) {
            Image(systemName: appState.currentTrack.isPlaying ? "play.circle.fill" : "music.note")
                .foregroundColor(appState.isConnected ? (appState.currentTrack.isPlaying ? .red : .primary) : .secondary)
                .font(.system(size: 13, weight: .semibold))

            if appState.isConnected && !appState.currentTrack.title.isEmpty {
                Text(truncatedTitle(appState.currentTrack.title))
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
            }
        }
    }

    private func truncatedTitle(_ title: String) -> String {
        if title.count > 22 {
            return String(title.prefix(20)) + "…"
        }
        return title
    }
}

