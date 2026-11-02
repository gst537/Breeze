import Foundation
import SwiftUI
import AppKit

public final class AppState: ObservableObject, LocalWebSocketServerDelegate {
    public static let shared = AppState()

    @Published public var currentTrack: TrackState = .empty
    @Published public var connectionCount: Int = 0

    public var isConnected: Bool {
        connectionCount > 0
    }

    private let server = LocalWebSocketServer()
    private let hotkeyManager = GlobalHotkeyManager.shared

    private init() {
        server.delegate = self
        setupHotkeys()
    }

    public func start() {
        server.start()
        hotkeyManager.registerHotkeys()
    }

    public func stop() {
        server.stop()
        hotkeyManager.unregisterHotkeys()
    }

    private func setupHotkeys() {
        hotkeyManager.onTogglePlay = { [weak self] in
            self?.togglePlay()
        }
        hotkeyManager.onNextTrack = { [weak self] in
            self?.next()
        }
        hotkeyManager.onPreviousTrack = { [weak self] in
            self?.previous()
        }
        hotkeyManager.onVolumeUp = { [weak self] in
            guard let self = self else { return }
            let newVol = min(self.currentTrack.volume + 0.05, 1.0)
            self.setVolume(newVol)
        }
        hotkeyManager.onVolumeDown = { [weak self] in
            guard let self = self else { return }
            let newVol = max(self.currentTrack.volume - 0.05, 0.0)
            self.setVolume(newVol)
        }
    }

    // MARK: - Actions
    public func togglePlay() {
        currentTrack.isPlaying.toggle()
        server.send(command: .togglePlay)
    }

    public func play() {
        currentTrack.isPlaying = true
        server.send(command: .play)
    }

    public func pause() {
        currentTrack.isPlaying = false
        server.send(command: .pause)
    }

    public func next() {
        server.send(command: .next)
    }

    public func previous() {
        server.send(command: .previous)
    }

    public func seek(to seconds: Double) {
        currentTrack.currentTime = seconds
        server.send(command: .seek(to: seconds))
    }

    public func setVolume(_ volume: Double) {
        currentTrack.volume = volume
        server.send(command: .setVolume(volume))
    }

    public func openWebPlayer() {
        if let url = URL(string: "https://music.youtube.com") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - LocalWebSocketServerDelegate
    public func server(_ server: LocalWebSocketServer, didReceiveTrackState state: TrackState) {
        self.currentTrack = state
    }

    public func server(_ server: LocalWebSocketServer, didChangeConnectionCount count: Int) {
        self.connectionCount = count
        if count == 0 {
            // When disconnected, mark track as not playing
            self.currentTrack.isPlaying = false
        }
    }
}

