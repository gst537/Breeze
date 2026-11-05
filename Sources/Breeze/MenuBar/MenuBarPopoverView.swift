import SwiftUI

// MARK: - MenuBarPopoverView

/// Compact, elegant Obsidian Black & Electric Cyan Breeze companion card.
struct MenuBarPopoverView: View {
    @Bindable var playerService: PlayerService

    @State private var isSeeking = false
    @State private var seekPosition: TimeInterval = 0

    private let breezeAccent = Color(red: 0.0, green: 0.824, blue: 1.0) // #00D2FF Breeze Aurora Electric Cyan

    var body: some View {
        ZStack {
            Color.black

            VStack(spacing: 14) {
                // Track Info Header
                HStack(spacing: 12) {
                    // Artwork Thumbnail
                    if let track = self.playerService.currentTrack {
                        SongThumbnailView(song: track, size: 52, cornerRadius: 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color(white: 0.1))
                            .frame(width: 52, height: 52)
                            .overlay(
                                Image(systemName: "music.note")
                                    .font(.system(size: 20))
                                    .foregroundStyle(self.breezeAccent)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
                            )
                    }

                    // Metadata
                    VStack(alignment: .leading, spacing: 3) {
                        Text(self.playerService.currentTrack?.title ?? "Not Playing")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(self.artistNames)
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }

                // Scrubber Section
                VStack(spacing: 4) {
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Track background
                            Capsule()
                                .fill(Color.white.opacity(0.15))
                                .frame(height: 4)

                            // Played progress
                            Capsule()
                                .fill(self.breezeAccent)
                                .frame(width: self.progressWidth(in: geometry.size.width), height: 4)
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    self.isSeeking = true
                                    let percentage = max(0, min(1, value.location.x / geometry.size.width))
                                    self.seekPosition = percentage * max(1, self.playerService.duration)
                                }
                                .onEnded { value in
                                    let percentage = max(0, min(1, value.location.x / geometry.size.width))
                                    let targetTime = percentage * max(1, self.playerService.duration)
                                    Task {
                                        await self.playerService.seek(to: targetTime)
                                        self.isSeeking = false
                                    }
                                }
                        )
                    }
                    .frame(height: 10)

                    // Timestamps
                    HStack {
                        Text(self.formattedTime(self.currentTime))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.5))

                        Spacer()

                        Text(self.formattedTime(self.playerService.duration))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                // Playback Controls
                HStack(spacing: 24) {
                    // Previous
                    Button(action: { Task { await self.playerService.previous() } }) {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(self.playerService.currentTrack == nil)

                    // Play / Pause (Crimson Hero Button)
                    Button(action: { Task { await self.playerService.playPause() } }) {
                        ZStack {
                            Circle()
                                .fill(self.breezeAccent)
                                .frame(width: 36, height: 36)

                            Image(systemName: self.playerService.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: self.playerService.isPlaying ? 0 : 1)
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(self.playerService.currentTrack == nil)

                    // Next
                    Button(action: { Task { await self.playerService.next() } }) {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .disabled(self.playerService.currentTrack == nil)
                }

                // Volume Slider Row
                HStack(spacing: 8) {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.4))

                    Slider(
                        value: Binding(
                            get: { self.playerService.volume },
                            set: { newValue in
                                self.playerService.setVolumeImmediately(newValue)
                                Task { await self.playerService.setVolume(newValue) }
                            }
                        ),
                        in: 0.0...1.0
                    )
                    .tint(self.breezeAccent)
                    .controlSize(.mini)

                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.4))
                }

                Divider()
                    .overlay(Color.white.opacity(0.08))

                // Footer Actions
                HStack {
                    Button(action: self.openMainWindow) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.forward.app")
                                .font(.system(size: 11))
                            Text("Open YT Music")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button(action: { NSApplication.shared.terminate(nil) }) {
                        Text("Quit")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
        }
        .frame(width: 290, height: 235)
        .overlay(
            RoundedRectangle(cornerRadius: 0)
                .stroke(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }

    private var artistNames: String {
        guard let track = self.playerService.currentTrack else { return "Ready to play" }
        let names = track.artists.map(\.name).joined(separator: ", ")
        return names.isEmpty ? "Unknown Artist" : names
    }

    private var currentTime: TimeInterval {
        self.isSeeking ? self.seekPosition : self.playerService.progress
    }

    private func progressWidth(in totalWidth: CGFloat) -> CGFloat {
        guard self.playerService.duration > 0 else { return 0 }
        let progress = min(1.0, max(0.0, self.currentTime / self.playerService.duration))
        return totalWidth * CGFloat(progress)
    }

    private func formattedTime(_ interval: TimeInterval) -> String {
        guard interval.isFinite && interval >= 0 else { return "0:00" }
        let totalSeconds = Int(interval)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private func openMainWindow() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        for window in NSApplication.shared.windows where window.canBecomeMain {
            window.makeKeyAndOrderFront(nil)
            return
        }
    }
}

