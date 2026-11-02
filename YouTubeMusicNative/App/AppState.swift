import Foundation
import SwiftUI
import AppKit

public final class AppState: ObservableObject, LocalWebSocketServerDelegate {
    public static let shared = AppState()

    @Published public var currentTrack: TrackState = .empty
    @Published public var connectionCount: Int = 1 // Built-in player is always connected

    public var isConnected: Bool {
        true
    }

    private let webViewManager = WebViewManager.shared
    private let server = LocalWebSocketServer()
    private let hotkeyManager = GlobalHotkeyManager.shared

    private init() {
        server.delegate = self
        setupHotkeys()
        setupWebViewBridge()
    }

    public func start() {
        server.start()
        hotkeyManager.registerHotkeys()
    }

    public func stop() {
        server.stop()
        hotkeyManager.unregisterHotkeys()
    }

    private func setupWebViewBridge() {
        webViewManager.onTrackStateUpdate = { [weak self] state in
            DispatchQueue.main.async {
                self?.currentTrack = state
            }
        }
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
        webViewManager.togglePlay()
        server.send(command: .togglePlay)
    }

    public func play() {
        currentTrack.isPlaying = true
        webViewManager.play()
        server.send(command: .play)
    }

    public func pause() {
        currentTrack.isPlaying = false
        webViewManager.pause()
        server.send(command: .pause)
    }

    public func next() {
        webViewManager.next()
        server.send(command: .next)
    }

    public func previous() {
        webViewManager.previous()
        server.send(command: .previous)
    }

    public func seek(to seconds: Double) {
        currentTrack.currentTime = seconds
        webViewManager.seek(to: seconds)
        server.send(command: .seek(to: seconds))
    }

    public func setVolume(_ volume: Double) {
        currentTrack.volume = volume
        webViewManager.setVolume(volume)
        server.send(command: .setVolume(volume))
    }

    public func showPlayerWindow() {
        webViewManager.showPlayerWindow()
    }

    public func openWebPlayer() {
        showPlayerWindow()
    }

    // MARK: - LocalWebSocketServerDelegate
    public func server(_ server: LocalWebSocketServer, didReceiveTrackState state: TrackState) {
        self.currentTrack = state
    }

    public func server(_ server: LocalWebSocketServer, didChangeConnectionCount count: Int) {
        // Kept for external Safari connections if active
    }
}
