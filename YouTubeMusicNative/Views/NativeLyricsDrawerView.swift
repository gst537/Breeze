import SwiftUI
import AppKit

public struct NativeLyricsDrawerView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var lyricsManager = LyricsManager.shared
    @ObservedObject private var colorExtractor = ColorExtractor.shared

    let onClose: () -> Void

    public init(appState: AppState = .shared, onClose: @escaping () -> Void = {}) {
        self.appState = appState
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "quote.bubble.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(red: 1.0, green: 0.16, blue: 0.28))
                    Text("Live Lyrics")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white.opacity(0.6))
                }
                .buttonStyle(.plain)
                .help("Close Lyrics Drawer")
            }
            .padding(.horizontal, 18)
            .padding(.top, 24)
            .padding(.bottom, 12)

            Divider()
                .background(Color.white.opacity(0.08))

            // Lyrics ScrollView
            if lyricsManager.lines.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "music.mic")
                        .font(.system(size: 32))
                        .foregroundColor(.white.opacity(0.3))
                    Text("No Synchronized Lyrics")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    Text("Lyrics will appear automatically when playing supported songs.")
                        .font(.system(size: 11.5))
                        .foregroundColor(.white.opacity(0.4))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Spacer()
                }
                .padding(.bottom, 76)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 20) {
                            ForEach(Array(lyricsManager.lines.enumerated()), id: \.offset) { index, line in
                                let isActive = index == lyricsManager.activeLineIndex
                                Text(line.text)
                                    .font(.system(size: isActive ? 18 : 15, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundColor(isActive ? .white : .white.opacity(0.40))
                                    .scaleEffect(isActive ? 1.04 : 1.0, anchor: .leading)
                                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: isActive)
                                    .id(index)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        appState.seek(to: line.startTime)
                                    }
                            }
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 24)
                        .padding(.bottom, 80) // Clearance inset for floating AppleMusicPlayerBarView (height 72pt)
                    }
                    .onChangeCompat(of: lyricsManager.activeLineIndex) { _, newIndex in
                        guard let idx = newIndex, idx >= 0 else { return }
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                            proxy.scrollTo(idx, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(width: 340)
        .background(
            ZStack {
                Rectangle()
                    .fill(Color(red: 0.08, green: 0.08, blue: 0.10).opacity(0.85))
                    .background(.ultraThinMaterial)

                HStack {
                    Divider()
                        .background(Color.white.opacity(0.08))
                    Spacer()
                }
            }
        )
    }
}
