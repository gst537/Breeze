import SwiftUI

// MARK: - BreezeMood

enum BreezeMood: String, CaseIterable, Identifiable {
    case chill = "Chill Flow"
    case focus = "Deep Focus"
    case energy = "High Energy"
    case nightDrive = "Night Drive"
    case discovery = "Discovery"

    var id: String { self.rawValue }

    var icon: String {
        switch self {
        case .chill: "leaf.fill"
        case .focus: "target"
        case .energy: "bolt.fill"
        case .nightDrive: "moon.stars.fill"
        case .discovery: "sparkles"
        }
    }

    var searchQueryModifier: String {
        switch self {
        case .chill: "chill acoustic lofi"
        case .focus: "ambient focus study instrumental"
        case .energy: "energy electronic workout"
        case .nightDrive: "synthwave night drive vibing"
        case .discovery: "indie hidden gems"
        }
    }
}

// MARK: - BreezeFlowBar

/// "Breeze Flow" Instant Mood DJ Bar.
/// Floating glassmorphic capsules that let the user instantly morph their upcoming
/// queue to match their vibe without interrupting the currently playing song.
struct BreezeFlowBar: View {
    let client: any YTMusicClientProtocol
    @Environment(PlayerService.self) private var playerService

    @State private var activeMood: BreezeMood?
    @State private var isLoadingMood = false

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "waveform.and.sparkles")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(self.cyanAccent)
                Text("FLOW")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.06), in: Capsule())

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(BreezeMood.allCases) { mood in
                        let isSelected = self.activeMood == mood

                        Button {
                            self.selectMood(mood)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: mood.icon)
                                    .font(.system(size: 11, weight: isSelected ? .bold : .regular))
                                    .foregroundStyle(isSelected ? .black : self.cyanAccent)

                                Text(mood.rawValue)
                                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                    .foregroundStyle(isSelected ? .black : .white.opacity(0.85))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(isSelected ? self.cyanAccent : Color.white.opacity(0.06))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(
                                        isSelected ? self.cyanAccent : Color.white.opacity(0.12),
                                        lineWidth: 0.5
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .scaleEffect(isSelected ? 1.03 : 1.0)
                        .animation(.spring(response: 0.28, dampingFraction: 0.7), value: isSelected)
                    }
                }
            }

            if self.isLoadingMood {
                ProgressView()
                    .controlSize(.small)
                    .tint(self.cyanAccent)
                    .frame(width: 16, height: 16)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }

    private func selectMood(_ mood: BreezeMood) {
        if self.activeMood == mood {
            self.activeMood = nil
            return
        }

        self.activeMood = mood
        self.isLoadingMood = true

        Task { @MainActor in
            defer { self.isLoadingMood = false }

            let query: String
            if let track = self.playerService.currentTrack, let artist = track.artists.first?.name {
                query = "\(artist) \(mood.searchQueryModifier)"
            } else {
                query = mood.searchQueryModifier
            }

            do {
                let response = try await self.client.search(query: query)
                let songs = response.songs.isEmpty ? response.items.compactMap { item -> Song? in
                    switch item {
                    case let .song(s): return s
                    case let .video(v): return v
                    default: return nil
                    }
                } : response.songs
                guard !songs.isEmpty else { return }

                // Inject the top mood tracks into upcoming queue without stopping playback
                let newTracks = Array(songs.prefix(8))
                self.playerService.insertNextInQueue(newTracks)
                HapticService.perform(.success)
            } catch {
                DiagnosticsLogger.player.error("BreezeFlow: Failed to query mood \(mood.rawValue): \(error.localizedDescription)")
            }
        }
    }
}
