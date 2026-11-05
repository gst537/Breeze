import Foundation
import SwiftUI
import Combine

@MainActor
public final class LibraryViewModel: ObservableObject {
    public static let shared = LibraryViewModel()

    // MARK: - Published State
    @Published public private(set) var likedTracks: [CatalogTrack] = []
    @Published public private(set) var playlists: [CatalogCard] = []
    @Published public private(set) var historyTracks: [CatalogTrack] = []
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var isRefreshing: Bool = false
    @Published public private(set) var errorMessage: String? = nil

    private var cancellables = Set<AnyCancellable>()
    private let session = URLSession.shared

    public init() {
        loadFallbackLibrary()
        setupAuthObserver()
    }

    // MARK: - Library Data Fetching
    public func fetchLibrary() async {
        guard AuthManager.shared.isSignedIn else {
            self.loadFallbackLibrary()
            self.isLoading = false
            self.errorMessage = nil
            return
        }

        self.isLoading = true
        self.errorMessage = nil

        async let fetchedLiked = fetchLikedTracksSafe()
        async let fetchedPlaylists = fetchPlaylistsSafe()
        async let fetchedHistory = fetchHistorySafe()

        let (liked, lists, hist) = await (fetchedLiked, fetchedPlaylists, fetchedHistory)

        guard AuthManager.shared.isSignedIn else {
            self.loadFallbackLibrary()
            self.isLoading = false
            return
        }

        self.likedTracks = liked.isEmpty ? CatalogService.shared.likedTracks : liked
        self.playlists = lists
        self.historyTracks = hist
        self.isLoading = false
    }

    public func refresh() async {
        self.isRefreshing = true
        await fetchLibrary()
        self.isRefreshing = false
    }

    // MARK: - Safe Network Requests
    private func fetchLikedTracksSafe() async -> [CatalogTrack] {
        do {
            let tracks = try await YTMusicClient.shared.fetchLikedTracks()
            if !tracks.isEmpty {
                return tracks
            }
        } catch {
            // Proceed to fallback
        }
        return CatalogService.shared.likedTracks
    }

    private func fetchPlaylistsSafe() async -> [CatalogCard] {
        do {
            let requestBody = InnerTubeBrowseRequest(browseId: "FEmusic_liked_playlists")
            let encoder = JSONEncoder()
            let bodyData = try encoder.encode(requestBody)
            let request = YTMusicClient.shared.buildRequest(endpoint: "browse", bodyData: bodyData)

            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode), !data.isEmpty else {
                return []
            }

            let browseResponse = try JSONDecoder().decode(InnerTubeBrowseResponse.self, from: data)
            let parsed = InnerTubeHomeParser.parse(response: browseResponse)

            var cards: [CatalogCard] = []
            for shelf in parsed.shelves {
                cards.append(contentsOf: shelf.cards)
            }
            return cards
        } catch {
            return []
        }
    }

    private func fetchHistorySafe() async -> [CatalogTrack] {
        do {
            let requestBody = InnerTubeBrowseRequest(browseId: "FEmusic_history")
            let encoder = JSONEncoder()
            let bodyData = try encoder.encode(requestBody)
            let request = YTMusicClient.shared.buildRequest(endpoint: "browse", bodyData: bodyData)

            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode), !data.isEmpty else {
                return []
            }

            let browseResponse = try JSONDecoder().decode(InnerTubeBrowseResponse.self, from: data)
            let parsed = InnerTubeHomeParser.parse(response: browseResponse)
            if !parsed.trendingTracks.isEmpty {
                return parsed.trendingTracks
            }

            var tracks: [CatalogTrack] = []
            for shelf in parsed.shelves {
                for card in shelf.cards {
                    tracks.append(CatalogTrack(
                        title: card.title,
                        artist: card.subtitle,
                        artworkUrl: card.artworkUrl,
                        videoId: card.videoId
                    ))
                }
            }
            return tracks
        } catch {
            return []
        }
    }

    // MARK: - Reactive Auth State Observation
    private func setupAuthObserver() {
        AuthManager.shared.$isSignedIn
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                Task { @MainActor in
                    await self.fetchLibrary()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Unauthenticated Graceful Fallback
    private func loadFallbackLibrary() {
        self.likedTracks = CatalogService.shared.likedTracks
        self.playlists = [
            CatalogCard(
                title: "Top 50 - Global",
                subtitle: "YouTube Music • Playlist",
                artworkUrl: "https://i.ytimg.com/vi/k1OU4CqguLw/hqdefault.jpg",
                videoId: "k1OU4CqguLw",
                badge: "CHART"
            ),
            CatalogCard(
                title: "Chill & Focus Beats",
                subtitle: "Lo-Fi Instrumental • 45 songs",
                artworkUrl: "https://i.ytimg.com/vi/u15tEo0wsQI/hqdefault.jpg",
                videoId: "u15tEo0wsQI",
                badge: "RELAX"
            )
        ]
        self.historyTracks = []
    }
}
