import Foundation
import SwiftUI
import Combine

// MARK: - Codable Cache DTOs for Persistent Storage

public struct CachedTrack: Codable, Equatable {
    public let id: String
    public let title: String
    public let artist: String
    public let album: String
    public let duration: String
    public let artworkUrl: String
    public let videoId: String
    public let query: String

    public init(from track: CatalogTrack) {
        self.id = track.id
        self.title = track.title
        self.artist = track.artist
        self.album = track.album
        self.duration = track.duration
        self.artworkUrl = track.artworkUrl
        self.videoId = track.videoId
        self.query = track.query
    }

    public func toCatalogTrack() -> CatalogTrack {
        CatalogTrack(
            id: id,
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            artworkUrl: artworkUrl,
            videoId: videoId,
            query: query
        )
    }
}

public struct CachedCard: Codable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let artworkUrl: String
    public let videoId: String
    public let query: String
    public let badge: String?

    public init(from card: CatalogCard) {
        self.id = card.id
        self.title = card.title
        self.subtitle = card.subtitle
        self.artworkUrl = card.artworkUrl
        self.videoId = card.videoId
        self.query = card.query
        self.badge = card.badge
    }

    public func toCatalogCard() -> CatalogCard {
        CatalogCard(
            id: id,
            title: title,
            subtitle: subtitle,
            artworkUrl: artworkUrl,
            videoId: videoId,
            query: query,
            badge: badge
        )
    }
}

public struct CachedShelf: Codable, Equatable {
    public let id: String
    public let title: String
    public let subtitle: String?
    public let cards: [CachedCard]

    public init(from shelf: CatalogShelf) {
        self.id = shelf.id
        self.title = shelf.title
        self.subtitle = shelf.subtitle
        self.cards = shelf.cards.map { CachedCard(from: $0) }
    }

    public func toCatalogShelf() -> CatalogShelf {
        CatalogShelf(
            id: id,
            title: title,
            subtitle: subtitle,
            cards: cards.map { $0.toCatalogCard() }
        )
    }
}

public struct HomeCachePayload: Codable {
    public let shelves: [CachedShelf]
    public let trendingTracks: [CachedTrack]
    public let quickPicks: [CachedCard]
    public let timestamp: Date

    public init(shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard], timestamp: Date = Date()) {
        self.shelves = shelves.map { CachedShelf(from: $0) }
        self.trendingTracks = trendingTracks.map { CachedTrack(from: $0) }
        self.quickPicks = quickPicks.map { CachedCard(from: $0) }
        self.timestamp = timestamp
    }
}

// MARK: - HomeViewModel

@MainActor
public final class HomeViewModel: ObservableObject {
    public static let shared = HomeViewModel()

    // MARK: - Published State
    @Published public private(set) var shelves: [CatalogShelf] = []
    @Published public private(set) var quickPicks: [CatalogCard] = []
    @Published public private(set) var trendingTracks: [CatalogTrack] = []
    @Published public var selectedFilter: String = "All"
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var lastRefreshed: Date? = nil
    @Published public private(set) var errorMessage: String? = nil

    public let filterOptions = ["All", "Energize", "Relax", "Workout", "Commute", "Focus", "Party"]

    // MARK: - Internal Storage
    private var baseShelves: [CatalogShelf] = []
    private var baseTrending: [CatalogTrack] = []
    private var cancellables = Set<AnyCancellable>()
    private let cacheKey = "YTM_HomeViewModel_Cache_v1"

    public init() {
        loadCachedState()
        setupBindings()
    }

    // MARK: - API Dispatch & Caching
    public func fetchHome(forceRefresh: Bool = false) async {
        self.isLoading = true
        self.errorMessage = nil

        do {
            let response = try await YTMusicClient.shared.fetchHome()
            self.baseShelves = response.shelves
            self.baseTrending = response.trendingTracks
            self.quickPicks = response.quickPicks
            self.applyFilter(self.selectedFilter)
            self.lastRefreshed = Date()
            self.isLoading = false
            self.persistStateToCache()

            // Keep CatalogService in sync for legacy views and test compatibility
            CatalogService.shared.updateLiveCatalog(
                shelves: response.shelves,
                tracks: response.trendingTracks
            )
        } catch {
            self.errorMessage = error.localizedDescription
            self.isLoading = false
            if self.shelves.isEmpty {
                self.loadDefaultFallbackCatalog()
            }
        }
    }

    public func refresh() async {
        await fetchHome(forceRefresh: true)
    }

    // MARK: - Mood & Category Filtering
    public func selectFilter(_ filter: String) {
        selectedFilter = filter
        applyFilter(filter)
    }

    private func applyFilter(_ filter: String) {
        if filter == "All" {
            self.shelves = baseShelves
            self.trendingTracks = baseTrending
            return
        }

        let query = filter.lowercased()
        let matchingShelves = baseShelves.filter { shelf in
            shelf.title.localizedCaseInsensitiveContains(query) ||
            (shelf.subtitle?.localizedCaseInsensitiveContains(query) ?? false) ||
            shelf.cards.contains { card in
                card.title.localizedCaseInsensitiveContains(query) ||
                card.subtitle.localizedCaseInsensitiveContains(query) ||
                (card.badge?.localizedCaseInsensitiveContains(query) ?? false)
            }
        }

        if !matchingShelves.isEmpty {
            self.shelves = matchingShelves
        } else {
            self.shelves = baseShelves
        }
    }

    // MARK: - Local Persistence
    private func loadCachedState() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(HomeCachePayload.self, from: data) {
            let loadedShelves = cached.shelves.map { $0.toCatalogShelf() }
            let loadedTrending = cached.trendingTracks.map { $0.toCatalogTrack() }
            let loadedPicks = cached.quickPicks.map { $0.toCatalogCard() }

            self.baseShelves = loadedShelves
            self.shelves = loadedShelves
            self.baseTrending = loadedTrending
            self.trendingTracks = loadedTrending
            self.quickPicks = loadedPicks
            self.lastRefreshed = cached.timestamp
        } else {
            loadDefaultFallbackCatalog()
        }
    }

    private func persistStateToCache() {
        let payload = HomeCachePayload(
            shelves: baseShelves,
            trendingTracks: baseTrending,
            quickPicks: quickPicks,
            timestamp: Date()
        )
        if let encoded = try? JSONEncoder().encode(payload) {
            UserDefaults.standard.set(encoded, forKey: cacheKey)
        }
    }

    // MARK: - Reactive Auth Observation
    private func setupBindings() {
        AuthManager.shared.$isSignedIn
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                Task { @MainActor in
                    await self.fetchHome(forceRefresh: true)
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Default Catalog Fallback
    private func loadDefaultFallbackCatalog() {
        let defaultShelves = CatalogService.shared.homeShelves
        let defaultTrending = CatalogService.shared.trendingTracks

        self.baseShelves = defaultShelves
        self.shelves = defaultShelves
        self.baseTrending = defaultTrending
        self.trendingTracks = defaultTrending

        if !defaultShelves.isEmpty {
            self.quickPicks = defaultShelves.first?.cards ?? []
        }
    }
}
