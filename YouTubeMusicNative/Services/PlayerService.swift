import Foundation
import WebKit
import Combine
import SwiftUI

// MARK: - Playback Engine State

public enum PlaybackEngineState: Equatable {
    case idle
    case loading(videoId: String)
    case playing
    case paused
    case buffering
    case ended
    case error(String)

    public var isPlaying: Bool {
        if case .playing = self { return true }
        return false
    }
}

// MARK: - TrackState Identifiable Extension

extension TrackState: Identifiable {
    public var id: String {
        if title.isEmpty && artist.isEmpty { return "" }
        return "\(title)_\(artist)"
    }
}

// MARK: - Unified PlayerService

@MainActor
public final class PlayerService: ObservableObject {
    public static let shared = PlayerService()

    // MARK: - Published Playback State
    @Published public private(set) var engineState: PlaybackEngineState = .idle
    @Published public private(set) var currentTrack: TrackState = .empty
    @Published public private(set) var queue: [CatalogTrack] = []
    @Published public private(set) var queueIndex: Int = 0
    @Published public private(set) var currentTime: Double = 0.0
    @Published public private(set) var duration: Double = 0.0
    @Published public private(set) var volume: Double = 1.0
    @Published public private(set) var isMuted: Bool = false
    @Published public private(set) var repeatMode: String = "NONE"
    @Published public private(set) var isShuffled: Bool = false
    @Published public private(set) var likeStatus: String = "INDIFFERENT"

    private let webViewManager = WebViewManager.shared
    private var cancellables = Set<AnyCancellable>()
    private var queueTask: Task<Void, Never>?

    public init() {
        bindWebViewBridge()
    }

    // MARK: - Core Playback Commands

    /// Loads and plays a video by videoId into the headless WebKit playback engine (#movie_player).
    public func loadAndPlay(videoId: String, queue: [CatalogTrack]? = nil) {
        let cleanId = videoId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanId.isEmpty else { return }

        self.engineState = .loading(videoId: cleanId)

        if let q = queue, !q.isEmpty {
            self.queue = q
            if let idx = q.firstIndex(where: { $0.videoId == cleanId }) {
                self.queueIndex = idx
            }
        }

        // Fetch watch next queue in background to synchronize upcoming recommendations
        fetchNextQueueForTrack(videoId: cleanId)

        let js = """
        (function() {
            const vid = "\(cleanId)";
            const p = document.getElementById('movie_player') ||
                      (document.querySelector('ytmusic-player') && document.querySelector('ytmusic-player').player_) ||
                      (document.querySelector('#player') && document.querySelector('#player').player_);
            if (p && typeof p.loadVideoById === 'function') {
                p.loadVideoById(vid);
                p.playVideo();
                return;
            }
            if (p && typeof p.loadVideoByPlayerVars === 'function') {
                p.loadVideoByPlayerVars({ videoId: vid });
                p.playVideo();
                return;
            }
            const qItem = document.querySelector(`ytmusic-player-queue-item[video-id="${vid}"]`);
            if (qItem) { qItem.click(); return; }
            location.href = 'https://music.youtube.com/watch?v=' + vid;
        })();
        """
        evaluateScript(js)
    }

    /// Plays a track using metadata and videoId (satisfies PROJECT.md M2 ↔ M3 interface contract).
    public func playTrack(
        videoId: String,
        title: String = "",
        artist: String = "",
        album: String = "",
        artworkUrl: String? = nil,
        queue: [CatalogTrack]? = nil
    ) {
        if !title.isEmpty || !artist.isEmpty {
            let optimisticTrack = TrackState(
                title: title,
                artist: artist,
                album: album,
                artworkUrl: artworkUrl ?? "",
                isPlaying: true,
                currentTime: 0.0,
                duration: duration > 0 ? duration : 210.0,
                volume: volume,
                likeStatus: likeStatus,
                repeatMode: repeatMode,
                isShuffled: isShuffled
            )
            self.currentTrack = optimisticTrack
            AppState.shared.currentTrack = optimisticTrack
            NowPlayingManager.shared.update(with: optimisticTrack)
        }

        loadAndPlay(videoId: videoId, queue: queue)
    }

    /// Convenience overload for CatalogTrack items.
    public func playTrack(_ track: CatalogTrack, queue: [CatalogTrack]? = nil) {
        if !track.videoId.isEmpty {
            playTrack(
                videoId: track.videoId,
                title: track.title,
                artist: track.artist,
                album: track.album,
                artworkUrl: track.artworkUrl,
                queue: queue
            )
        } else {
            AppState.shared.searchAndPlay(query: track.query)
        }
    }

    public func play() {
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.playVideo === 'function') { p.playVideo(); return; }
            const v = document.querySelector('video');
            if (v && v.paused) { v.play(); return; }
            const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
        self.engineState = .playing
    }

    public func pause() {
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.pauseVideo === 'function') { p.pauseVideo(); return; }
            const v = document.querySelector('video');
            if (v && !v.paused) { v.pause(); return; }
            const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
        self.engineState = .paused
    }

    public func togglePlayPause() {
        if currentTrack.isPlaying || engineState == .playing {
            pause()
        } else {
            play()
        }
    }

    public func togglePlay() {
        togglePlayPause()
    }

    public func next() {
        if queueIndex + 1 < queue.count {
            queueIndex += 1
            let nextTrack = queue[queueIndex]
            loadAndPlay(videoId: nextTrack.videoId)
        } else {
            let js = "document.querySelector('ytmusic-player-bar .next-button, #left-controls .next-button, .next-button')?.click();"
            evaluateScript(js)
        }
    }

    public func previous() {
        if currentTime > 3.0 {
            seek(to: 0.0)
        } else if queueIndex > 0 {
            queueIndex -= 1
            let prevTrack = queue[queueIndex]
            loadAndPlay(videoId: prevTrack.videoId)
        } else {
            let js = "document.querySelector('ytmusic-player-bar .previous-button, #left-controls .previous-button, .previous-button')?.click();"
            evaluateScript(js)
        }
    }

    public func seek(to seconds: Double) {
        let clamped = duration > 0 ? max(0.0, min(seconds, duration)) : max(0.0, seconds)
        self.currentTime = clamped

        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.seekTo === 'function') { p.seekTo(\(clamped), true); return; }
            const v = document.querySelector('video');
            if (v) v.currentTime = \(clamped);
        })();
        """
        evaluateScript(js)
    }

    public func setVolume(_ volume: Double) {
        let clamped = max(0.0, min(1.0, volume))
        self.volume = clamped
        self.isMuted = (clamped == 0.0)
        let pct = Int(clamped * 100)

        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.setVolume === 'function') { p.setVolume(\(pct)); return; }
            const v = document.querySelector('video');
            if (v) v.volume = \(clamped);
        })();
        """
        evaluateScript(js)
    }

    public func toggleLike() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer #button-shape-like button') ||
                        document.querySelector('ytmusic-like-button-renderer #button-shape-like button') ||
                        document.querySelector('ytmusic-player-bar .like');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
    }

    public func toggleShuffle() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .shuffle') ||
                        document.querySelector('tp-yt-paper-icon-button.shuffle');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
    }

    public func toggleRepeat() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .repeat') ||
                        document.querySelector('tp-yt-paper-icon-button.repeat');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
    }

    // MARK: - Queue Synchronization
    private func fetchNextQueueForTrack(videoId: String) {
        queueTask?.cancel()
        queueTask = Task { [weak self] in
            do {
                let payload = try await YTMusicClient.shared.fetchNextQueue(videoId: videoId)
                guard let self = self else { return }
                await MainActor.run {
                    guard !payload.queue.isEmpty else { return }
                    if self.queue.isEmpty || self.queue.count <= 1 {
                        self.queue = payload.queue
                        self.queueIndex = 0
                        AppState.shared.queueTracks = payload.queue
                    }
                }
            } catch {
                // Non-fatal, queue remains intact
            }
        }
    }

    // MARK: - Bridge & Event Synchronization
    public func markEnded() {
        self.engineState = .ended
    }

    private func bindWebViewBridge() {
        // Observe AppState.shared.$currentTrack to mirror any track state updates
        AppState.shared.$currentTrack
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                guard let self = self else { return }
                self.currentTrack = state
                self.currentTime = state.currentTime
                self.duration = state.duration
                self.volume = state.volume
                self.repeatMode = state.repeatMode
                self.isShuffled = state.isShuffled
                self.likeStatus = state.likeStatus

                if self.currentTrack.id.isEmpty && !state.isPlaying {
                    self.engineState = .idle
                } else if state.duration > 0 && state.currentTime >= state.duration && !state.isPlaying {
                    self.engineState = .ended
                } else if state.isPlaying {
                    self.engineState = .playing
                } else {
                    self.engineState = .paused
                }
            }
            .store(in: &cancellables)
    }

    private func evaluateScript(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.webViewManager.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }
}
