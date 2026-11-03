import Foundation
import Combine

public final class CatalogService: ObservableObject {
    public static let shared = CatalogService()

    @Published public var activeSection: NavigationSection = .home
    @Published public var selectedFilter: String = "All"
    @Published public var homeShelves: [CatalogShelf] = []
    @Published public var trendingTracks: [CatalogTrack] = []
    @Published public var exploreShelves: [CatalogShelf] = []
    @Published public var likedTracks: [CatalogTrack] = []

    public let filterOptions = ["All", "Energize", "Relax", "Focus", "Party", "Workout"]

    private init() {
        loadDefaultCatalog()
    }

    public func selectSection(_ section: NavigationSection) {
        self.activeSection = section
    }

    public func playTrack(_ track: CatalogTrack) {
        WebViewManager.shared.searchAndPlay(query: track.query)
    }

    public func playCard(_ card: CatalogCard) {
        WebViewManager.shared.searchAndPlay(query: card.query)
    }

    private func loadDefaultCatalog() {
        // Quick Picks & Trending Mixes (Apple Music Shelf Style)
        let quickPicks = CatalogShelf(
            title: "Quick Picks",
            subtitle: "Listen again and picks based on your recent activity",
            cards: [
                CatalogCard(title: "One Name", subtitle: "Jailer 2 • Anirudh", artworkUrl: "", query: "One Name Jailer 2 Anirudh", badge: "HOT"),
                CatalogCard(title: "Tollywood Party", subtitle: "Top Telugu Hits • 50 Songs", artworkUrl: "", query: "Tollywood Party playlist", badge: "MIX"),
                CatalogCard(title: "Bollywood Recharger", subtitle: "High Energy Dance Tracks", artworkUrl: "", query: "Bollywood Recharger playlist", badge: "MIX"),
                CatalogCard(title: "Haryanvi Party", subtitle: "Viral Folk & Beats", artworkUrl: "", query: "Haryanvi Party playlist"),
                CatalogCard(title: "Punjabi Party", subtitle: "Bhangra & Pop Hits", artworkUrl: "", query: "Punjabi Party playlist")
            ]
        )

        let heavyRotation = CatalogShelf(
            title: "Today's Hits & New Releases",
            subtitle: "The most played songs right now",
            cards: [
                CatalogCard(title: "Veezha Veera", subtitle: "OM Chapter • Tippu & Sai", artworkUrl: "", query: "Veezha Veera OM Chapter"),
                CatalogCard(title: "Powerhouse", subtitle: "Coolie • Anirudh & Arivu", artworkUrl: "", query: "Powerhouse Coolie Anirudh"),
                CatalogCard(title: "Dhurandhar", subtitle: "Shashwat Sachdev & Hanumankind", artworkUrl: "", query: "Dhurandhar Title Track"),
                CatalogCard(title: "Vazhithunaiye", subtitle: "Dragon • Leon James", artworkUrl: "", query: "Vazhithunaiye Dragon"),
                CatalogCard(title: "Thinking of You", subtitle: "Global Top Tracks", artworkUrl: "", query: "Thinking of You music")
            ]
        )

        self.homeShelves = [quickPicks, heavyRotation]

        // Top Songs Table
        self.trendingTracks = [
            CatalogTrack(title: "One Name (From 'Jailer 2')", artist: "Anirudh Ravichander & Super Subu", album: "Jailer 2", duration: "3:25", query: "One Name Jailer 2"),
            CatalogTrack(title: "Veezha Veera", artist: "Sai Abhyankkar, Tippu & Arun", album: "OM Chapter", duration: "3:57", query: "Veezha Veera"),
            CatalogTrack(title: "Powerhouse", artist: "Anirudh Ravichander & Arivu", album: "Coolie", duration: "3:27", query: "Powerhouse Coolie"),
            CatalogTrack(title: "Dhurandhar", artist: "Shashwat Sachdev & Hanumankind", album: "Dhurandhar", duration: "2:36", query: "Dhurandhar Title Track"),
            CatalogTrack(title: "Cruel Summer", artist: "Taylor Swift", album: "Lover", duration: "2:58", query: "Cruel Summer Taylor Swift"),
            CatalogTrack(title: "Starboy", artist: "The Weeknd ft. Daft Punk", album: "Starboy", duration: "3:50", query: "Starboy The Weeknd"),
            CatalogTrack(title: "Blinding Lights", artist: "The Weeknd", album: "After Hours", duration: "3:20", query: "Blinding Lights")
        ]

        // Explore Shelves
        self.exploreShelves = [
            CatalogShelf(
                title: "Top Charts",
                subtitle: "Updated daily",
                cards: [
                    CatalogCard(title: "Top 100 Global", subtitle: "Global Daily Hits", query: "Top 100 Global YouTube Music", badge: "CHART"),
                    CatalogCard(title: "Top 100 India", subtitle: "India Most Played", query: "Top 100 India YouTube Music", badge: "CHART"),
                    CatalogCard(title: "Viral 50", subtitle: "Trending on Socials", query: "Viral 50 YouTube Music", badge: "TRENDING")
                ]
            ),
            CatalogShelf(
                title: "Moods & Genres",
                subtitle: "Music for every moment",
                cards: [
                    CatalogCard(title: "Chill & Ambient", subtitle: "Lo-Fi, Beats, Acoustic", query: "Chill Ambient Lo-Fi music"),
                    CatalogCard(title: "Gym & Workout", subtitle: "High BPM, EDM, Trap", query: "Gym Workout motivation music"),
                    CatalogCard(title: "Focus & Coding", subtitle: "Deep Work Synthwave", query: "Focus synthwave instrumental music"),
                    CatalogCard(title: "Bollywood Acoustic", subtitle: "Soulful unplugged hits", query: "Bollywood Acoustic Unplugged playlist")
                ]
            )
        ]

        // Liked Tracks
        self.likedTracks = [
            CatalogTrack(title: "One Name (From 'Jailer 2')", artist: "Anirudh Ravichander", album: "Jailer 2", duration: "3:25", query: "One Name Jailer 2"),
            CatalogTrack(title: "Powerhouse", artist: "Anirudh Ravichander & Arivu", album: "Coolie", duration: "3:27", query: "Powerhouse Coolie")
        ]
    }
}
