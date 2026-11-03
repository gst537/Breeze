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
        if !track.videoId.isEmpty {
            WebViewManager.shared.playVideo(videoId: track.videoId)
        } else {
            WebViewManager.shared.searchAndPlay(query: track.query)
        }
    }

    public func playCard(_ card: CatalogCard) {
        if !card.videoId.isEmpty {
            WebViewManager.shared.playVideo(videoId: card.videoId)
        } else {
            WebViewManager.shared.searchAndPlay(query: card.query)
        }
    }

    public func updateLiveCatalog(shelves: [CatalogShelf], tracks: [CatalogTrack]) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if !shelves.isEmpty {
                self.homeShelves = shelves
            }
            if !tracks.isEmpty {
                self.trendingTracks = tracks
            }
        }
    }

    private func loadDefaultCatalog() {
        // Quick Picks & Trending Mixes (Apple Music Shelf Style) with real CDN artwork
        let quickPicks = CatalogShelf(
            title: "Quick Picks",
            subtitle: "Listen again and picks based on your recent activity",
            cards: [
                CatalogCard(
                    title: "One Name",
                    subtitle: "Jailer 2 • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/5y_J1K0zU_M/hqdefault.jpg",
                    videoId: "5y_J1K0zU_M",
                    query: "One Name Jailer 2 Anirudh",
                    badge: "HOT"
                ),
                CatalogCard(
                    title: "Tollywood Party",
                    subtitle: "Top Telugu Hits • 50 Songs",
                    artworkUrl: "https://i.ytimg.com/vi/d8E8Z7T1q9A/hqdefault.jpg",
                    videoId: "d8E8Z7T1q9A",
                    query: "Tollywood Party playlist",
                    badge: "MIX"
                ),
                CatalogCard(
                    title: "Bollywood Recharger",
                    subtitle: "High Energy Dance Tracks",
                    artworkUrl: "https://i.ytimg.com/vi/k4v7Y8wG_2M/hqdefault.jpg",
                    videoId: "k4v7Y8wG_2M",
                    query: "Bollywood Recharger playlist",
                    badge: "MIX"
                ),
                CatalogCard(
                    title: "Haryanvi Party",
                    subtitle: "Viral Folk & Beats",
                    artworkUrl: "https://i.ytimg.com/vi/mQ2v7k9Xw1A/hqdefault.jpg",
                    videoId: "mQ2v7k9Xw1A",
                    query: "Haryanvi Party playlist"
                ),
                CatalogCard(
                    title: "Punjabi Party",
                    subtitle: "Bhangra & Pop Hits",
                    artworkUrl: "https://i.ytimg.com/vi/Vf_pQ8Y3y5w/hqdefault.jpg",
                    videoId: "Vf_pQ8Y3y5w",
                    query: "Punjabi Party playlist"
                )
            ]
        )

        let heavyRotation = CatalogShelf(
            title: "Today's Hits & New Releases",
            subtitle: "The most played songs right now",
            cards: [
                CatalogCard(
                    title: "Veezha Veera",
                    subtitle: "OM Chapter • Tippu & Sai",
                    artworkUrl: "https://i.ytimg.com/vi/hT_nvWreIhg/hqdefault.jpg",
                    videoId: "hT_nvWreIhg",
                    query: "Veezha Veera OM Chapter"
                ),
                CatalogCard(
                    title: "Powerhouse",
                    subtitle: "Coolie • Anirudh & Arivu",
                    artworkUrl: "https://i.ytimg.com/vi/e-ORhEE9VVg/hqdefault.jpg",
                    videoId: "e-ORhEE9VVg",
                    query: "Powerhouse Coolie Anirudh"
                ),
                CatalogCard(
                    title: "Dhurandhar",
                    subtitle: "Shashwat Sachdev & Hanumankind",
                    artworkUrl: "https://i.ytimg.com/vi/kJQP7kiw5Fk/hqdefault.jpg",
                    videoId: "kJQP7kiw5Fk",
                    query: "Dhurandhar Title Track"
                ),
                CatalogCard(
                    title: "Vazhithunaiye",
                    subtitle: "Dragon • Leon James",
                    artworkUrl: "https://i.ytimg.com/vi/9bZkp7q19f0/hqdefault.jpg",
                    videoId: "9bZkp7q19f0",
                    query: "Vazhithunaiye Dragon"
                ),
                CatalogCard(
                    title: "Cruel Summer",
                    subtitle: "Taylor Swift • Lover",
                    artworkUrl: "https://i.ytimg.com/vi/ic8j13U_6_8/hqdefault.jpg",
                    videoId: "ic8j13U_6_8",
                    query: "Cruel Summer Taylor Swift"
                )
            ]
        )

        self.homeShelves = [quickPicks, heavyRotation]

        // Top Songs Table with real artwork
        self.trendingTracks = [
            CatalogTrack(
                title: "One Name (From 'Jailer 2')",
                artist: "Anirudh Ravichander & Super Subu",
                album: "Jailer 2",
                duration: "3:25",
                artworkUrl: "https://i.ytimg.com/vi/5y_J1K0zU_M/hqdefault.jpg",
                videoId: "5y_J1K0zU_M",
                query: "One Name Jailer 2"
            ),
            CatalogTrack(
                title: "Veezha Veera",
                artist: "Sai Abhyankkar, Tippu & Arun",
                album: "OM Chapter",
                duration: "3:57",
                artworkUrl: "https://i.ytimg.com/vi/hT_nvWreIhg/hqdefault.jpg",
                videoId: "hT_nvWreIhg",
                query: "Veezha Veera"
            ),
            CatalogTrack(
                title: "Powerhouse",
                artist: "Anirudh Ravichander & Arivu",
                album: "Coolie",
                duration: "3:27",
                artworkUrl: "https://i.ytimg.com/vi/e-ORhEE9VVg/hqdefault.jpg",
                videoId: "e-ORhEE9VVg",
                query: "Powerhouse Coolie"
            ),
            CatalogTrack(
                title: "Dhurandhar",
                artist: "Shashwat Sachdev & Hanumankind",
                album: "Dhurandhar",
                duration: "2:36",
                artworkUrl: "https://i.ytimg.com/vi/kJQP7kiw5Fk/hqdefault.jpg",
                videoId: "kJQP7kiw5Fk",
                query: "Dhurandhar Title Track"
            ),
            CatalogTrack(
                title: "Cruel Summer",
                artist: "Taylor Swift",
                album: "Lover",
                duration: "2:58",
                artworkUrl: "https://i.ytimg.com/vi/ic8j13U_6_8/hqdefault.jpg",
                videoId: "ic8j13U_6_8",
                query: "Cruel Summer Taylor Swift"
            ),
            CatalogTrack(
                title: "Blinding Lights",
                artist: "The Weeknd",
                album: "After Hours",
                duration: "3:20",
                artworkUrl: "https://i.ytimg.com/vi/4NRXx6U8ABQ/hqdefault.jpg",
                videoId: "4NRXx6U8ABQ",
                query: "Blinding Lights The Weeknd"
            ),
            CatalogTrack(
                title: "Starboy",
                artist: "The Weeknd ft. Daft Punk",
                album: "Starboy",
                duration: "3:50",
                artworkUrl: "https://i.ytimg.com/vi/34Na4j8AVgA/hqdefault.jpg",
                videoId: "34Na4j8AVgA",
                query: "Starboy The Weeknd"
            )
        ]

        // Explore Shelves
        self.exploreShelves = [
            CatalogShelf(
                title: "Top Charts",
                subtitle: "Updated daily",
                cards: [
                    CatalogCard(
                        title: "Top 100 Global",
                        subtitle: "Global Daily Hits",
                        artworkUrl: "https://i.ytimg.com/vi/4NRXx6U8ABQ/hqdefault.jpg",
                        videoId: "4NRXx6U8ABQ",
                        query: "Top 100 Global YouTube Music",
                        badge: "CHART"
                    ),
                    CatalogCard(
                        title: "Top 100 India",
                        subtitle: "India Most Played",
                        artworkUrl: "https://i.ytimg.com/vi/5y_J1K0zU_M/hqdefault.jpg",
                        videoId: "5y_J1K0zU_M",
                        query: "Top 100 India YouTube Music",
                        badge: "CHART"
                    ),
                    CatalogCard(
                        title: "Viral 50",
                        subtitle: "Trending on Socials",
                        artworkUrl: "https://i.ytimg.com/vi/kJQP7kiw5Fk/hqdefault.jpg",
                        videoId: "kJQP7kiw5Fk",
                        query: "Viral 50 YouTube Music",
                        badge: "TRENDING"
                    )
                ]
            ),
            CatalogShelf(
                title: "Moods & Genres",
                subtitle: "Music for every moment",
                cards: [
                    CatalogCard(
                        title: "Chill & Ambient",
                        subtitle: "Lo-Fi, Beats, Acoustic",
                        artworkUrl: "https://i.ytimg.com/vi/ic8j13U_6_8/hqdefault.jpg",
                        videoId: "ic8j13U_6_8",
                        query: "Chill Ambient Lo-Fi music"
                    ),
                    CatalogCard(
                        title: "Gym & Workout",
                        subtitle: "High BPM, EDM, Trap",
                        artworkUrl: "https://i.ytimg.com/vi/e-ORhEE9VVg/hqdefault.jpg",
                        videoId: "e-ORhEE9VVg",
                        query: "Gym Workout motivation music"
                    ),
                    CatalogCard(
                        title: "Focus & Coding",
                        subtitle: "Deep Work Synthwave",
                        artworkUrl: "https://i.ytimg.com/vi/34Na4j8AVgA/hqdefault.jpg",
                        videoId: "34Na4j8AVgA",
                        query: "Focus synthwave instrumental music"
                    )
                ]
            )
        ]

        // Liked Tracks
        self.likedTracks = [
            CatalogTrack(
                title: "One Name (From 'Jailer 2')",
                artist: "Anirudh Ravichander",
                album: "Jailer 2",
                duration: "3:25",
                artworkUrl: "https://i.ytimg.com/vi/5y_J1K0zU_M/hqdefault.jpg",
                videoId: "5y_J1K0zU_M",
                query: "One Name Jailer 2"
            ),
            CatalogTrack(
                title: "Powerhouse",
                artist: "Anirudh Ravichander & Arivu",
                album: "Coolie",
                duration: "3:27",
                artworkUrl: "https://i.ytimg.com/vi/e-ORhEE9VVg/hqdefault.jpg",
                videoId: "e-ORhEE9VVg",
                query: "Powerhouse Coolie"
            )
        ]
    }
}
