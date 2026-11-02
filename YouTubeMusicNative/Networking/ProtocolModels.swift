import Foundation

public struct TrackState: Codable, Equatable {
    public var title: String
    public var artist: String
    public var album: String
    public var artworkUrl: String
    public var isPlaying: Bool
    public var currentTime: Double
    public var duration: Double
    public var volume: Double

    public init(
        title: String = "",
        artist: String = "",
        album: String = "",
        artworkUrl: String = "",
        isPlaying: Bool = false,
        currentTime: Double = 0,
        duration: Double = 0,
        volume: Double = 1.0
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkUrl = artworkUrl
        self.isPlaying = isPlaying
        self.currentTime = currentTime
        self.duration = duration
        self.volume = volume
    }

    public static let empty = TrackState()
}

public struct OutboundCommand: Codable {
    public let action: String
    public let value: Double?

    public init(action: String, value: Double? = nil) {
        self.action = action
        self.value = value
    }

    public static let togglePlay = OutboundCommand(action: "togglePlay")
    public static let play = OutboundCommand(action: "play")
    public static let pause = OutboundCommand(action: "pause")
    public static let next = OutboundCommand(action: "next")
    public static let previous = OutboundCommand(action: "previous")

    public static func seek(to seconds: Double) -> OutboundCommand {
        OutboundCommand(action: "seek", value: seconds)
    }

    public static func setVolume(_ volume: Double) -> OutboundCommand {
        OutboundCommand(action: "setVolume", value: volume)
    }
}

