import SwiftUI
import AppKit

public struct LyricsStageView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var lyricsManager = LyricsManager.shared
    public var compact: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.24, blue: 0.34), Color(red: 0.88, green: 0.05, blue: 0.18)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public init(appState: AppState = .shared, compact: Bool = false) {
        self.appState = appState
        self.compact = compact
    }

    public var body: some View {
        ZStack {
            if lyricsManager.isLoading && lyricsManager.lines.isEmpty && lyricsManager.rawPlainText.isEmpty {
                loadingStageView
            } else if lyricsManager.hasSyncedLyrics && !lyricsManager.lines.isEmpty {
                syncedLyricsScrollView
            } else if !lyricsManager.rawPlainText.isEmpty {
                plainLyricsScrollView
            } else {
                emptyLyricsStageView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            lyricsManager.fetchLyrics(for: appState.currentTrack)
        }
        .onReceive(appState.$currentTrack) { newTrack in
            lyricsManager.fetchLyrics(for: newTrack)
            lyricsManager.updateCurrentTime(newTrack.currentTime)
        }
    }

    // MARK: - Synchronized Auto-Scrolling Stage
    private var syncedLyricsScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: compact ? 12 : 22) {
                    if !compact {
                        // Header padding so first lyrics can center in large viewports
                        Spacer()
                            .frame(height: 120)
                    }

                    ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                        let isActive = (lyricsManager.activeLineIndex == index)
                        let isPast = (lyricsManager.activeLineIndex != nil && index < lyricsManager.activeLineIndex!)

                        Button(action: {
                            appState.seek(to: line.startTime)
                        }) {
                            HStack(spacing: compact ? 8 : 12) {
                                if isActive {
                                    Circle()
                                        .fill(crimson)
                                        .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                                        .shadow(color: crimson.opacity(0.8), radius: compact ? 3 : 6)
                                } else {
                                    Circle()
                                        .fill(Color.clear)
                                        .frame(width: compact ? 5 : 6, height: compact ? 5 : 6)
                                }

                                Text(line.text.isEmpty ? "♪" : line.text)
                                    .font(.system(size: compact ? (isActive ? 15 : 13) : (isActive ? 24 : 18),
                                                  weight: isActive ? .bold : .medium,
                                                  design: .rounded))
                                    .foregroundColor(isActive ? .white : (isPast ? .secondary.opacity(0.4) : .secondary.opacity(0.7)))
                                    .scaleEffect(isActive ? 1.02 : 1.0)
                                    .blur(radius: isActive ? 0 : (isPast ? 0.3 : 0))
                                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isActive)

                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(line.id)
                    }

                    if !compact {
                        // Bottom padding so last lyrics can center in large viewports
                        Spacer()
                            .frame(height: 180)
                    }
                }
                .padding(.horizontal, compact ? 16 : 48)
                .padding(.vertical, compact ? 14 : 0)
            }
            .onChangeCompat(of: lyricsManager.activeLineIndex) { _, newIndex in
                guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    proxy.scrollTo(lyricsManager.lines[idx].id, anchor: .center)
                }
            }
        }
    }

    // MARK: - Plain Unsynced Lyrics Stage
    private var plainLyricsScrollView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: compact ? 8 : 14) {
                Text(lyricsManager.rawPlainText)
                    .font(.system(size: compact ? 13 : 17, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineSpacing(compact ? 4 : 8)
                    .padding(.horizontal, compact ? 16 : 48)
                    .padding(.vertical, compact ? 14 : 32)
            }
            .frame(maxWidth: 640)
        }
    }

    // MARK: - Loading Shimmer
    private var loadingStageView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: crimson))
                .scaleEffect(1.2)

            Text("Syncing live lyrics…")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Empty State
    private var emptyLyricsStageView: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.04))
                    .frame(width: 72, height: 72)

                Image(systemName: "music.mic")
                    .font(.system(size: 32, weight: .regular))
                    .foregroundColor(.secondary.opacity(0.6))
            }

            VStack(spacing: 6) {
                Text("No Lyrics Available")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.primary)

                Text(appState.currentTrack.title.isEmpty ? "Play a track to see synchronized lyrics." : "This track appears to be instrumental or lyrics aren't available.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 340)
            }
        }
    }
}

