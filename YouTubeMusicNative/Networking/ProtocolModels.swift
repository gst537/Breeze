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
    public var likeStatus: String
    public var repeatMode: String
    public var isShuffled: Bool

    public init(
        title: String = "",
        artist: String = "",
        album: String = "",
        artworkUrl: String = "",
        isPlaying: Bool = false,
        currentTime: Double = 0,
        duration: Double = 0,
        volume: Double = 1.0,
        likeStatus: String = "INDIFFERENT",
        repeatMode: String = "NONE",
        isShuffled: Bool = false
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.artworkUrl = artworkUrl
        self.isPlaying = isPlaying
        self.currentTime = currentTime
        self.duration = duration
        self.volume = volume
        self.likeStatus = likeStatus
        self.repeatMode = repeatMode
        self.isShuffled = isShuffled
    }

    public static let empty = TrackState()

    enum CodingKeys: String, CodingKey {
        case title, artist, album, artworkUrl, isPlaying, currentTime, duration, volume
        case likeStatus, repeatMode, isShuffled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        self.artist = try container.decodeIfPresent(String.self, forKey: .artist) ?? ""
        self.album = try container.decodeIfPresent(String.self, forKey: .album) ?? ""
        self.artworkUrl = try container.decodeIfPresent(String.self, forKey: .artworkUrl) ?? ""
        self.isPlaying = try container.decodeIfPresent(Bool.self, forKey: .isPlaying) ?? false
        self.currentTime = try container.decodeIfPresent(Double.self, forKey: .currentTime) ?? 0.0

        // Handle null, missing, or NaN duration safely during track transitions
        if let decodedDuration = try? container.decodeIfPresent(Double.self, forKey: .duration),
           !decodedDuration.isNaN {
            self.duration = decodedDuration
        } else {
            self.duration = 0.0
        }

        self.volume = try container.decodeIfPresent(Double.self, forKey: .volume) ?? 1.0
        self.likeStatus = try container.decodeIfPresent(String.self, forKey: .likeStatus) ?? "INDIFFERENT"
        self.repeatMode = try container.decodeIfPresent(String.self, forKey: .repeatMode) ?? "NONE"
        self.isShuffled = try container.decodeIfPresent(Bool.self, forKey: .isShuffled) ?? false
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        try container.encode(artist, forKey: .artist)
        try container.encode(album, forKey: .album)
        try container.encode(artworkUrl, forKey: .artworkUrl)
        try container.encode(isPlaying, forKey: .isPlaying)
        try container.encode(currentTime, forKey: .currentTime)
        try container.encode(duration, forKey: .duration)
        try container.encode(volume, forKey: .volume)
        try container.encode(likeStatus, forKey: .likeStatus)
        try container.encode(repeatMode, forKey: .repeatMode)
        try container.encode(isShuffled, forKey: .isShuffled)
    }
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
    public static let toggleLike = OutboundCommand(action: "toggleLike")
    public static let toggleShuffle = OutboundCommand(action: "toggleShuffle")
    public static let toggleRepeat = OutboundCommand(action: "toggleRepeat")

    public static func seek(to seconds: Double) -> OutboundCommand {
        OutboundCommand(action: "seek", value: seconds)
    }

    public static func setVolume(_ volume: Double) -> OutboundCommand {
        OutboundCommand(action: "setVolume", value: volume)
    }
}

