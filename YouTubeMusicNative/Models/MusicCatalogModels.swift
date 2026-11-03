import Foundation
import SwiftUI

public enum NavigationSection: String, CaseIterable, Identifiable {
    case home = "Home"
    case explore = "Explore"
    case library = "Library"
    case liked = "Liked Songs"
    case search = "Search"
    case webView = "Web Client"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .explore: return "square.grid.2x2.fill"
        case .library: return "music.note.list"
        case .liked: return "heart.fill"
        case .search: return "magnifyingglass"
        case .webView: return "globe"
        }
    }
}

public struct CatalogTrack: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let artist: String
    public let album: String
    public let duration: String
    public let artworkUrl: String
    public let videoId: String
    public let query: String

    public init(
        id: String = UUID().uuidString,
        title: String,
        artist: String,
        album: String = "",
        duration: String = "3:30",
        artworkUrl: String = "",
        videoId: String = "",
        query: String = ""
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.artworkUrl = artworkUrl
        self.videoId = videoId
        self.query = query.isEmpty ? "\(title) \(artist)" : query
    }
}

public struct CatalogCard: Identifiable, Hashable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let artworkUrl: String
    public let videoId: String
    public let query: String
    public let badge: String?

    public init(
        id: String = UUID().uuidString,
        title: String,
        subtitle: String,
        artworkUrl: String = "",
        videoId: String = "",
        query: String = "",
        badge: String? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.artworkUrl = artworkUrl
        self.videoId = videoId
        self.query = query.isEmpty ? title : query
        self.badge = badge
    }
}

public struct CatalogShelf: Identifiable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let cards: [CatalogCard]

    public init(id: String = UUID().uuidString, title: String, subtitle: String? = nil, cards: [CatalogCard]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.cards = cards
    }
}
