import SwiftUI

public struct StatusItemView: View {
    @ObservedObject var appState: AppState
    @AppStorage("showTrackTitleInMenuBar") private var showTrackTitleInMenuBar: Bool = true

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        HStack(spacing: 6) {
            if appState.isConnected && appState.currentTrack.isPlaying {
                SoundwaveEqualizerView(color: Color(red: 1.0, green: 0.18, blue: 0.28))
            } else {
                Image(systemName: "music.note")
                    .foregroundColor(appState.isConnected ? .primary : .secondary)
                    .font(.system(size: 12, weight: .semibold))
            }

            if showTrackTitleInMenuBar && appState.isConnected && !appState.currentTrack.title.isEmpty {
                Text(truncatedTitle(appState.currentTrack.title))
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 2)
    }

    private func truncatedTitle(_ title: String) -> String {
        if title.count > 22 {
            return String(title.prefix(20)) + "…"
        }
        return title
    }
}

public struct SoundwaveEqualizerView: View {
    let color: Color

    public init(color: Color = Color(red: 1.0, green: 0.18, blue: 0.28)) {
        self.color = color
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 0.15)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(color)
                    .frame(width: 2.5, height: max(3.0, 11.0 * abs(sin(t * 7.0))))
                RoundedRectangle(cornerRadius: 1)
                    .fill(color)
                    .frame(width: 2.5, height: max(3.0, 13.0 * abs(sin(t * 5.2 + 1.2))))
                RoundedRectangle(cornerRadius: 1)
                    .fill(color)
                    .frame(width: 2.5, height: max(3.0, 9.5 * abs(sin(t * 6.1 + 2.4))))
            }
            .frame(width: 12, height: 13, alignment: .bottom)
        }
    }
}


