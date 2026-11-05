import Foundation
import SwiftUI
import AppKit

public final class AppState: ObservableObject, LocalWebSocketServerDelegate {
    public static let shared = AppState()

    @Published public var currentTrack: TrackState = .empty {
        didSet {
            // System Now Playing & Notifications
            NowPlayingManager.shared.update(with: currentTrack)
            NotificationManager.shared.notifyTrackChange(track: currentTrack)

            // Centrally advance synchronized lyrics progression
            LyricsManager.shared.updateCurrentTime(currentTrack.currentTime)

            // Track identity change: fetch lyrics and extract dynamic palette
            if currentTrack.title != oldValue.title || currentTrack.artist != oldValue.artist {
                LyricsManager.shared.fetchLyrics(for: currentTrack)
                if !currentTrack.artworkUrl.isEmpty {
                    ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)
                } else {
                    ColorExtractor.shared.resetToDefault()
                }
            } else if currentTrack.artworkUrl != oldValue.artworkUrl && !currentTrack.artworkUrl.isEmpty {
                ColorExtractor.shared.extractPalette(from: currentTrack.artworkUrl)
            }
        }
    }
    @Published public var connectionCount: Int = 1 // Built-in player is always connected
    @Published public var isZenMode: Bool = false {
        didSet {
            WebViewManager.shared.updateZenMode(isZen: isZenMode)
        }
    }
    @Published public var isQuickSearchPresented: Bool = false
    @Published public var isLyricsDrawerPresented: Bool = false
    @Published public var isFullscreenStagePresented: Bool = false
    @Published public var isExtendedPlayerPresented: Bool = false
    @Published public var queueTracks: [CatalogTrack] = []

    public var activeSection: NavigationSection {
        get { CatalogService.shared.activeSection }
        set { CatalogService.shared.selectSection(newValue) }
    }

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
        NowPlayingManager.shared.start()
        NotificationManager.shared.requestAuthorization()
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
        hotkeyManager.onToggleLike = { [weak self] in
            self?.toggleLike()
        }
        hotkeyManager.onToggleWindow = { [weak self] in
            self?.togglePlayerWindow()
        }
        hotkeyManager.onToggleMiniPlayer = {
            MiniPlayerWindowController.shared.toggle()
        }
        hotkeyManager.onQuickSearch = { [weak self] in
            self?.toggleQuickSearch()
        }
        hotkeyManager.onToggleDynamicIsland = {
            DynamicIslandWindowController.shared.toggle()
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

    public func toggleLike() {
        webViewManager.toggleLike()
        server.send(command: .toggleLike)
    }

    public func toggleShuffle() {
        webViewManager.toggleShuffle()
        server.send(command: .toggleShuffle)
    }

    public func toggleRepeat() {
        webViewManager.toggleRepeat()
        server.send(command: .toggleRepeat)
    }

    public func showPlayerWindow() {
        webViewManager.showPlayerWindow()
    }

    public func hidePlayerWindow() {
        webViewManager.hidePlayerWindow()
    }

    public func togglePlayerWindow() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let window = self.webViewManager.window else { return }
            if window.isVisible && window.isKeyWindow {
                self.webViewManager.hidePlayerWindow()
            } else {
                self.webViewManager.showPlayerWindow()
            }
        }
    }

    public func toggleMiniPlayer() {
        MiniPlayerWindowController.shared.toggle()
    }

    public func toggleZenMode() {
        isZenMode.toggle()
    }

    public func toggleQuickSearch() {
        showPlayerWindow()
        CatalogService.shared.selectSection(.search)
        isQuickSearchPresented.toggle()
    }

    public func toggleLyricsDrawer() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            isLyricsDrawerPresented.toggle()
        }
    }

    public func toggleFullscreenStage() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            isFullscreenStagePresented.toggle()
        }
    }

    public func toggleExtendedPlayer() {
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            isExtendedPlayerPresented.toggle()
        }
    }

    public func hideQuickSearch() {
        isQuickSearchPresented = false
    }

    public func searchAndPlay(query: String) {
        webViewManager.searchAndPlay(query: query)
    }

    public func openWebPlayer() {
        showPlayerWindow()
    }

    // MARK: - LocalWebSocketServerDelegate
    public func server(_ server: LocalWebSocketServer, didReceiveTrackState state: TrackState) {
        DispatchQueue.main.async {
            self.currentTrack = state
        }
    }

    public func server(_ server: LocalWebSocketServer, didChangeConnectionCount count: Int) {
        // Kept for external Safari connections if active
    }
}

// MARK: - Cross-Platform SwiftUI View Extensions
extension View {
    @ViewBuilder
    public func onChangeCompat<V: Equatable>(of value: V, _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void) -> some View {
        if #available(macOS 14.0, *) {
            self.onChange(of: value) { oldValue, newValue in
                action(oldValue, newValue)
            }
        } else {
            self.onChange(of: value) { newValue in
                action(newValue, newValue)
            }
        }
    }

    @ViewBuilder
    public func onChangeCompat<V: Equatable>(of value: V, _ action: @escaping (_ newValue: V) -> Void) -> some View {
        if #available(macOS 14.0, *) {
            self.onChange(of: value) { _, newValue in
                action(newValue)
            }
        } else {
            self.onChange(of: value) { newValue in
                action(newValue)
            }
        }
    }
}

