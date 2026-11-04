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
    @Published public var isFetchingLibrary: Bool = false

    public let filterOptions = ["All", "Energize", "Relax", "Focus", "Party", "Workout"]

    private init() {
        loadDefaultCatalog()
    }

    public func selectSection(_ section: NavigationSection) {
        self.activeSection = section
        if (section == .library || section == .liked) && AuthManager.shared.isSignedIn {
            fetchAuthenticatedLibrary()
        }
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

    public func fetchAuthenticatedLibrary() {
        guard AuthManager.shared.isSignedIn else { return }
        self.isFetchingLibrary = true

        let js = """
        (function() {
            // Fetch Liked Music (VLLM)
            fetch('/youtubei/v1/browse', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    context: { client: { clientName: 'WEB_REMIX', clientVersion: '1.20240101.01.00' } },
                    browseId: 'VLLM'
                })
            }).then(r => r.json()).then(data => {
                const tracks = [];
                try {
                    const contents = data.contents.singleColumnBrowseResultsRenderer.tabs[0].tabRenderer.content.sectionListRenderer.contents[0].musicPlaylistShelfRenderer.contents;
                    for (const item of contents) {
                        const renderer = item.musicResponsiveListItemRenderer;
                        if (!renderer) continue;
                        const title = renderer.flexColumns[0]?.musicResponsiveListItemFlexColumnRenderer?.title?.runs[0]?.text || '';
                        const artist = renderer.flexColumns[1]?.musicResponsiveListItemFlexColumnRenderer?.title?.runs[0]?.text || '';
                        const album = renderer.flexColumns[2]?.musicResponsiveListItemFlexColumnRenderer?.title?.runs[0]?.text || '';
                        const thumb = renderer.thumbnail?.musicThumbnailRenderer?.thumbnail?.thumbnails?.slice(-1)[0]?.url || '';
                        const vid = renderer.playlistItemData?.videoId || '';
                        if (title) {
                            tracks.push({ title: title, artist: artist, album: album, artworkUrl: thumb, videoId: vid });
                        }
                    }
                } catch(e) {}
                if (tracks.length > 0 && window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmCatalog) {
                    window.webkit.messageHandlers.ytmCatalog.postMessage(JSON.stringify({ likedTracks: tracks }));
                }
            }).catch(() => {});
        })();
        """

        WebViewManager.shared.webView?.evaluateJavaScript(js) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.isFetchingLibrary = false
            }
        }
    }

    private func loadDefaultCatalog() {
        // 1. Personalized "Listen again" Shelf (Matching User Profile & Image 1)
        let listenAgain = CatalogShelf(
            title: "Listen again",
            subtitle: "TARUN • Recent favorites",
            cards: [
                CatalogCard(
                    title: "Tiger Muthuvel Pandian",
                    subtitle: "Jailer 2 • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/k1OU4CqguLw/hqdefault.jpg",
                    videoId: "k1OU4CqguLw",
                    query: "Tiger Muthuvel Pandian Jailer 2",
                    badge: "RECENT"
                ),
                CatalogCard(
                    title: "Phantom Liberty",
                    subtitle: "Dawid Podsiadło • Cyberpunk",
                    artworkUrl: "https://i.ytimg.com/vi/u15tEo0wsQI/hqdefault.jpg",
                    videoId: "u15tEo0wsQI",
                    query: "Phantom Liberty Dawid Podsiadlo",
                    badge: "PLAYLIST"
                ),
                CatalogCard(
                    title: "Roddy Theme",
                    subtitle: "Jailer 2 • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/uX-iyNO1zno/hqdefault.jpg",
                    videoId: "uX-iyNO1zno",
                    query: "Roddy Theme Jailer 2 Anirudh"
                ),
                CatalogCard(
                    title: "Ordinary Person",
                    subtitle: "Leo • Anirudh & Nikhita",
                    artworkUrl: "https://i.ytimg.com/vi/WWr9086eWtY/hqdefault.jpg",
                    videoId: "WWr9086eWtY",
                    query: "Ordinary Person Leo Anirudh"
                ),
                CatalogCard(
                    title: "Veezha Veera",
                    subtitle: "OM Chapter 1 • Sai & Tippu",
                    artworkUrl: "https://i.ytimg.com/vi/-ZnYdmreOrk/hqdefault.jpg",
                    videoId: "-ZnYdmreOrk",
                    query: "Veezha Veera OM Chapter 1"
                ),
                CatalogCard(
                    title: "Vaari Jaavan",
                    subtitle: "Jyoti Nooran • Sufi Hits",
                    artworkUrl: "https://i.ytimg.com/vi/GG1_DsScm6U/hqdefault.jpg",
                    videoId: "GG1_DsScm6U",
                    query: "Vaari Jaavan Jyoti Nooran"
                )
            ]
        )

        let quickPicks = CatalogShelf(
            title: "Quick Picks",
            subtitle: "Start radio from a song",
            cards: [
                CatalogCard(
                    title: "One Name (From 'Jailer 2')",
                    subtitle: "Anirudh Ravichander • Super Subu",
                    artworkUrl: "https://i.ytimg.com/vi/isDo6u7QQ74/hqdefault.jpg",
                    videoId: "isDo6u7QQ74",
                    query: "One Name Jailer 2",
                    badge: "HOT"
                ),
                CatalogCard(
                    title: "Hunter Vantaar",
                    subtitle: "Vettaiyan • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/lIwhaTfqwzc/hqdefault.jpg",
                    videoId: "lIwhaTfqwzc",
                    query: "Hunter Vantaar Vettaiyan",
                    badge: "TRENDING"
                ),
                CatalogCard(
                    title: "Vazhithunaiye",
                    subtitle: "Dragon • Leon James",
                    artworkUrl: "https://i.ytimg.com/vi/U1JLtpJTe84/hqdefault.jpg",
                    videoId: "U1JLtpJTe84",
                    query: "Vazhithunaiye Dragon",
                    badge: "NEW"
                ),
                CatalogCard(
                    title: "Dhurandhar",
                    subtitle: "Shashwat Sachdev & Hanumankind",
                    artworkUrl: "https://i.ytimg.com/vi/1a5nyrMtRsk/hqdefault.jpg",
                    videoId: "1a5nyrMtRsk",
                    query: "Dhurandhar Title Track"
                ),
                CatalogCard(
                    title: "Powerhouse",
                    subtitle: "Coolie • Anirudh & Arivu",
                    artworkUrl: "https://i.ytimg.com/vi/OXHTlMPbX7o/hqdefault.jpg",
                    videoId: "OXHTlMPbX7o",
                    query: "Powerhouse Coolie"
                ),
                CatalogCard(
                    title: "Starboy",
                    subtitle: "The Weeknd ft. Daft Punk",
                    artworkUrl: "https://i.ytimg.com/vi/34Na4j8AVgA/hqdefault.jpg",
                    videoId: "34Na4j8AVgA",
                    query: "Starboy The Weeknd"
                )
            ]
        )

        let heavyRotation = CatalogShelf(
            title: "Today's Hits & New Releases",
            subtitle: "The most played songs right now",
            cards: [
                CatalogCard(
                    title: "Adiye",
                    subtitle: "Bachelor • GV Prakash",
                    artworkUrl: "https://i.ytimg.com/vi/2NrpwkyoTrI/hqdefault.jpg",
                    videoId: "2NrpwkyoTrI",
                    query: "Adiye Bachelor"
                ),
                CatalogCard(
                    title: "JD Intro",
                    subtitle: "Master • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/J25jHfjGa_A/hqdefault.jpg",
                    videoId: "J25jHfjGa_A",
                    query: "JD Intro Master"
                ),
                CatalogCard(
                    title: "One Name (From 'Jailer 2')",
                    subtitle: "Anirudh Ravichander",
                    artworkUrl: "https://i.ytimg.com/vi/isDo6u7QQ74/hqdefault.jpg",
                    videoId: "isDo6u7QQ74",
                    query: "One Name Jailer 2"
                ),
                CatalogCard(
                    title: "Hunter Vantaar",
                    subtitle: "Vettaiyan • Anirudh",
                    artworkUrl: "https://i.ytimg.com/vi/lIwhaTfqwzc/hqdefault.jpg",
                    videoId: "lIwhaTfqwzc",
                    query: "Hunter Vantaar Vettaiyan"
                ),
                CatalogCard(
                    title: "Powerhouse",
                    subtitle: "Coolie • Anirudh & Arivu",
                    artworkUrl: "https://i.ytimg.com/vi/OXHTlMPbX7o/hqdefault.jpg",
                    videoId: "OXHTlMPbX7o",
                    query: "Powerhouse Coolie Anirudh"
                )
            ]
        )

        self.homeShelves = [listenAgain, quickPicks, heavyRotation]

        // Top Songs Table with square cover art
        self.trendingTracks = [
            CatalogTrack(
                title: "Adiye",
                artist: "Dhibu Ninan Thomas & Kapil Kapilan",
                album: "Bachelor",
                duration: "4:32",
                artworkUrl: "https://i.ytimg.com/vi/2NrpwkyoTrI/hqdefault.jpg",
                videoId: "2NrpwkyoTrI",
                query: "Adiye Bachelor"
            ),
            CatalogTrack(
                title: "Tiger Muthuvel Pandian",
                artist: "Anirudh Ravichander & M.S Krsna",
                album: "Jailer 2",
                duration: "3:40",
                artworkUrl: "https://i.ytimg.com/vi/k1OU4CqguLw/hqdefault.jpg",
                videoId: "k1OU4CqguLw",
                query: "Tiger Muthuvel Pandian Jailer 2"
            ),
            CatalogTrack(
                title: "Ordinary Person",
                artist: "Anirudh Ravichander & Nikhita Gandhi",
                album: "Leo",
                duration: "2:46",
                artworkUrl: "https://i.ytimg.com/vi/WWr9086eWtY/hqdefault.jpg",
                videoId: "WWr9086eWtY",
                query: "Ordinary Person Leo"
            ),
            CatalogTrack(
                title: "Phantom Liberty",
                artist: "Dawid Podsiadło & P.T. Adamczyk",
                album: "Cyberpunk 2077",
                duration: "3:48",
                artworkUrl: "https://i.ytimg.com/vi/u15tEo0wsQI/hqdefault.jpg",
                videoId: "u15tEo0wsQI",
                query: "Phantom Liberty Dawid Podsiadlo"
            ),
            CatalogTrack(
                title: "Roddy Theme",
                artist: "Anirudh Ravichander",
                album: "Jailer 2",
                duration: "2:15",
                artworkUrl: "https://i.ytimg.com/vi/uX-iyNO1zno/hqdefault.jpg",
                videoId: "uX-iyNO1zno",
                query: "Roddy Theme Jailer 2"
            ),
            CatalogTrack(
                title: "Veezha Veera",
                artist: "Sai Abhyankkar & Tippu",
                album: "OM Chapter 1",
                duration: "3:57",
                artworkUrl: "https://i.ytimg.com/vi/-ZnYdmreOrk/hqdefault.jpg",
                videoId: "-ZnYdmreOrk",
                query: "Veezha Veera"
            ),
            CatalogTrack(
                title: "JD Intro",
                artist: "Anirudh Ravichander",
                album: "Master",
                duration: "1:20",
                artworkUrl: "https://i.ytimg.com/vi/J25jHfjGa_A/hqdefault.jpg",
                videoId: "J25jHfjGa_A",
                query: "JD Intro Master"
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
                        artworkUrl: "https://lh3.googleusercontent.com/4NRXx6U8ABQ_afterhours=w544-h544-l90-rj",
                        videoId: "4NRXx6U8ABQ",
                        query: "Top 100 Global YouTube Music",
                        badge: "CHART"
                    ),
                    CatalogCard(
                        title: "Top 100 India",
                        subtitle: "India Most Played",
                        artworkUrl: "https://lh3.googleusercontent.com/4WJ7A1e1O1TjM7v8m8lK_qY3y5w=w544-h544-l90-rj",
                        videoId: "5y_J1K0zU_M",
                        query: "Top 100 India YouTube Music",
                        badge: "CHART"
                    ),
                    CatalogCard(
                        title: "Viral 50",
                        subtitle: "Trending on Socials",
                        artworkUrl: "https://lh3.googleusercontent.com/kJQP7kiw5Fk_dhurandhar=w544-h544-l90-rj",
                        videoId: "kJQP7kiw5Fk",
                        query: "Viral 50 YouTube Music",
                        badge: "TRENDING"
                    )
                ]
            ),
            CatalogShelf(
                title: "New Releases & Genres",
                subtitle: "Fresh tracks & selected playlists",
                cards: [
                    CatalogCard(
                        title: "Chill & Focus",
                        subtitle: "Ambient and instrumental beats",
                        artworkUrl: "https://lh3.googleusercontent.com/ic8j13U_6_8_lover=w544-h544-l90-rj",
                        videoId: "ic8j13U_6_8",
                        query: "Chill Focus beats YouTube Music",
                        badge: "NEW"
                    ),
                    CatalogCard(
                        title: "High Energy Workout",
                        subtitle: "Heavy bass and EDM rhythm",
                        artworkUrl: "https://lh3.googleusercontent.com/e-ORhEE9VVg_powerhouse=w544-h544-l90-rj",
                        videoId: "e-ORhEE9VVg",
                        query: "High Energy Workout EDM",
                        badge: "PLAYLIST"
                    )
                ]
            )
        ]

        // Liked Tracks Default Fallback
        self.likedTracks = [
            CatalogTrack(
                title: "One Name (From 'Jailer 2')",
                artist: "Anirudh Ravichander",
                album: "Jailer 2",
                duration: "3:25",
                artworkUrl: "https://lh3.googleusercontent.com/4WJ7A1e1O1TjM7v8m8lK_qY3y5w=w544-h544-l90-rj",
                videoId: "5y_J1K0zU_M",
                query: "One Name Jailer 2"
            ),
            CatalogTrack(
                title: "Powerhouse",
                artist: "Anirudh Ravichander & Arivu",
                album: "Coolie",
                duration: "3:27",
                artworkUrl: "https://lh3.googleusercontent.com/e-ORhEE9VVg_powerhouse=w544-h544-l90-rj",
                videoId: "e-ORhEE9VVg",
                query: "Powerhouse Coolie"
            )
        ]
    }
}
