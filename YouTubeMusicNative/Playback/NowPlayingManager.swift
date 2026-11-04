import Foundation
import MediaPlayer
import AppKit

public final class NowPlayingManager {
    public static let shared = NowPlayingManager()

    private let infoCenter = MPNowPlayingInfoCenter.default()
    private let commandCenter = MPRemoteCommandCenter.shared()

    private var lastArtworkUrl: String = ""
    private var inFlightArtworkUrl: String?
    private var cachedArtwork: MPMediaItemArtwork?
    private let imageCache = NSCache<NSString, NSImage>()
    private var activeDataTask: URLSessionDataTask?
    private var isStarted = false

    /// When true, NowPlayingManager registers with MPNowPlayingInfoCenter and MPRemoteCommandCenter.
    /// In production, WebKit's media engine automatically registers a MediaRemote client (com.apple.WebKit.GPU)
    /// for the HTML5 audio stream. Keeping this disabled in the production app prevents duplicate players in macOS Control Center.
    public var isEnabled: Bool = false

    private init() {}

    public func start() {
        guard isEnabled else { return }
        guard !isStarted else { return }
        isStarted = true
        setupRemoteCommands()
    }

    public func teardown() {
        activeDataTask?.cancel()
        activeDataTask = nil
        inFlightArtworkUrl = nil
        cachedArtwork = nil
        lastArtworkUrl = ""
        infoCenter.nowPlayingInfo = nil
        commandCenter.playCommand.removeTarget(nil)
        commandCenter.pauseCommand.removeTarget(nil)
        commandCenter.togglePlayPauseCommand.removeTarget(nil)
        commandCenter.nextTrackCommand.removeTarget(nil)
        commandCenter.previousTrackCommand.removeTarget(nil)
        commandCenter.changePlaybackPositionCommand.removeTarget(nil)
        commandCenter.likeCommand.removeTarget(nil)
        isStarted = false
    }

    public func update(with track: TrackState) {
        if Thread.isMainThread {
            updateInternal(with: track)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.updateInternal(with: track)
            }
        }
    }

    private func updateInternal(with track: TrackState) {
        guard isEnabled else {
            infoCenter.nowPlayingInfo = nil
            return
        }

        guard !track.title.isEmpty else {
            activeDataTask?.cancel()
            activeDataTask = nil
            inFlightArtworkUrl = nil
            cachedArtwork = nil
            lastArtworkUrl = ""
            infoCenter.nowPlayingInfo = nil
            commandCenter.likeCommand.isActive = false
            return
        }

        commandCenter.likeCommand.isActive = (track.likeStatus == "LIKE")

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: track.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: track.isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0
        ]

        if !track.artworkUrl.isEmpty {
            let targetUrlString = track.artworkUrl
            if targetUrlString == lastArtworkUrl, let artwork = cachedArtwork {
                info[MPMediaItemPropertyArtwork] = artwork
                self.infoCenter.nowPlayingInfo = info
            } else if let cachedImage = imageCache.object(forKey: targetUrlString as NSString) {
                if inFlightArtworkUrl != nil {
                    activeDataTask?.cancel()
                    activeDataTask = nil
                    inFlightArtworkUrl = nil
                }
                lastArtworkUrl = targetUrlString
                let artwork = MPMediaItemArtwork(boundsSize: cachedImage.size) { _ in cachedImage }
                self.cachedArtwork = artwork
                info[MPMediaItemPropertyArtwork] = artwork
                self.infoCenter.nowPlayingInfo = info
            } else if targetUrlString == inFlightArtworkUrl {
                // Download is already in-flight for this exact URL, do not cancel or restart
                self.infoCenter.nowPlayingInfo = info
            } else if let url = URL(string: targetUrlString) {
                activeDataTask?.cancel()
                activeDataTask = nil
                inFlightArtworkUrl = targetUrlString
                self.infoCenter.nowPlayingInfo = info

                activeDataTask = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
                    DispatchQueue.main.async {
                        guard let self = self else { return }
                        guard self.inFlightArtworkUrl == targetUrlString else { return }
                        self.inFlightArtworkUrl = nil
                        self.activeDataTask = nil

                        guard error == nil, let data = data, let image = NSImage(data: data) else { return }
                        self.imageCache.setObject(image, forKey: targetUrlString as NSString)
                        self.lastArtworkUrl = targetUrlString
                        let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
                        self.cachedArtwork = artwork
                        var updated = self.infoCenter.nowPlayingInfo ?? [:]
                        updated[MPMediaItemPropertyArtwork] = artwork
                        self.infoCenter.nowPlayingInfo = updated
                    }
                }
                activeDataTask?.resume()
            } else {
                self.infoCenter.nowPlayingInfo = info
            }
        } else {
            self.cachedArtwork = nil
            self.lastArtworkUrl = ""
            self.inFlightArtworkUrl = nil
            self.activeDataTask?.cancel()
            self.activeDataTask = nil
            self.infoCenter.nowPlayingInfo = info
        }
    }

    private func setupRemoteCommands() {
        // Play / Pause / Toggle
        commandCenter.playCommand.isEnabled = true
        commandCenter.playCommand.removeTarget(nil)
        commandCenter.playCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.play()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.play()
                }
            }
            return .success
        }

        commandCenter.pauseCommand.isEnabled = true
        commandCenter.pauseCommand.removeTarget(nil)
        commandCenter.pauseCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.pause()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.pause()
                }
            }
            return .success
        }

        commandCenter.togglePlayPauseCommand.isEnabled = true
        commandCenter.togglePlayPauseCommand.removeTarget(nil)
        commandCenter.togglePlayPauseCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.togglePlay()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.togglePlay()
                }
            }
            return .success
        }

        // Track Navigation
        commandCenter.nextTrackCommand.isEnabled = true
        commandCenter.nextTrackCommand.removeTarget(nil)
        commandCenter.nextTrackCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.next()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.next()
                }
            }
            return .success
        }

        commandCenter.previousTrackCommand.isEnabled = true
        commandCenter.previousTrackCommand.removeTarget(nil)
        commandCenter.previousTrackCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.previous()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.previous()
                }
            }
            return .success
        }

        // Scrubber / Seek
        commandCenter.changePlaybackPositionCommand.isEnabled = true
        commandCenter.changePlaybackPositionCommand.removeTarget(nil)
        commandCenter.changePlaybackPositionCommand.addTarget { event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            let position = posEvent.positionTime
            if Thread.isMainThread {
                AppState.shared.seek(to: position)
            } else {
                DispatchQueue.main.async {
                    AppState.shared.seek(to: position)
                }
            }
            return .success
        }

        // Like Command
        commandCenter.likeCommand.isEnabled = true
        commandCenter.likeCommand.removeTarget(nil)
        commandCenter.likeCommand.addTarget { _ in
            if Thread.isMainThread {
                AppState.shared.toggleLike()
            } else {
                DispatchQueue.main.async {
                    AppState.shared.toggleLike()
                }
            }
            return .success
        }
    }
}
