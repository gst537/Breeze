import SwiftUI

// MARK: - AirflowStageSheet

/// Dedicated immersive Airflow Stage overlay.
/// Combines full-bleed reactive harmonics with large album artwork and playback controls.
struct AirflowStageSheet: View {
    @Environment(PlayerService.self) private var playerService
    @Environment(\.dismiss) private var dismiss

    private let cyanAccent = Color(red: 0.0, green: 0.824, blue: 1.0)

    var body: some View {
        ZStack {
            // Full-bleed reactive Airflow wave canvas
            AirflowVisualizerView(isCompact: false, showsParticles: true)
                .ignoresSafeArea()

            // Header close affordance
            VStack {
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: "wind")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(self.cyanAccent)
                        Text("BREEZE AIRFLOW")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(2.0)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(
                        Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                    )

                    Spacer()

                    Button {
                        self.dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("Close Airflow Stage")
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Spacer()

                // Center Stage: Album Art & Track Info
                if let track = self.playerService.currentTrack {
                    VStack(spacing: 24) {
                        SongThumbnailView(song: track, size: 280, cornerRadius: 20)
                            .shadow(color: self.cyanAccent.opacity(0.35), radius: 36, x: 0, y: 12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 0.5)
                            )

                        VStack(spacing: 6) {
                            Text(track.title)
                                .font(.system(size: 26, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .multilineTextAlignment(.center)

                            Text(track.artists.map(\.name).joined(separator: ", "))
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(self.cyanAccent.opacity(0.9))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: 480)
                    }
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "music.note")
                            .font(.system(size: 64))
                            .foregroundStyle(self.cyanAccent.opacity(0.6))
                        Text("No Track Playing")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }

                Spacer()

                // Bottom Transport Capsule
                HStack(spacing: 28) {
                    Button {
                        Task { await self.playerService.previous() }
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task { await self.playerService.playPause() }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(self.cyanAccent)
                                .frame(width: 56, height: 56)
                                .shadow(color: self.cyanAccent.opacity(0.4), radius: 16)

                            Image(systemName: self.playerService.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.black)
                                .offset(x: self.playerService.isPlaying ? 0 : 2)
                        }
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task { await self.playerService.next() }
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 32)
                .padding(.vertical, 16)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(
                    Capsule().stroke(Color.white.opacity(0.15), lineWidth: 0.5)
                )
                .padding(.bottom, 36)
            }
        }
        .frame(minWidth: 700, minHeight: 550)
    }
}

