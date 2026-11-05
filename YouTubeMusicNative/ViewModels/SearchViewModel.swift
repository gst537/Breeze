import Foundation
import SwiftUI
import Combine

// MARK: - Search Scope & Result Types

public enum SearchScope: String, CaseIterable, Identifiable {
    case all = "Top Results"
    case songs = "Songs"
    case albums = "Albums"
    case artists = "Artists"
    case playlists = "Playlists"

    public var id: String { rawValue }

    public var filter: SearchFilter {
        switch self {
        case .all: return .all
        case .songs: return .songs
        case .albums: return .albums
        case .artists: return .artists
        case .playlists: return .playlists
        }
    }
}

public typealias InPageSearchResultItem = SearchViewModel.SearchResultItem

public struct CategorizedSearchResults {
    public var topResult: SearchViewModel.SearchResultItem?
    public var songs: [CatalogTrack]
    public var albums: [CatalogCard]
    public var artists: [CatalogCard]
    public var playlists: [CatalogCard]

    public init(
        topResult: SearchViewModel.SearchResultItem? = nil,
        songs: [CatalogTrack] = [],
        albums: [CatalogCard] = [],
        artists: [CatalogCard] = [],
        playlists: [CatalogCard] = []
    ) {
        self.topResult = topResult
        self.songs = songs
        self.albums = albums
        self.artists = artists
        self.playlists = playlists
    }

    public static let empty = CategorizedSearchResults()
}

// MARK: - SearchViewModel

@MainActor
public final class SearchViewModel: ObservableObject {
    public static let shared = SearchViewModel()

    public struct SearchResultItem: Identifiable, Hashable {
        public let id: String
        public let title: String
        public let subtitle: String
        public let artworkUrl: String
        public let type: SearchItemType
        public let videoId: String?
        public let browseId: String?

        public enum SearchItemType: String, Codable {
            case song, album, artist, playlist
        }

        public init(
            id: String = UUID().uuidString,
            title: String,
            subtitle: String,
            artworkUrl: String,
            type: SearchItemType,
            videoId: String? = nil,
            browseId: String? = nil
        ) {
            self.id = id
            self.title = title
            self.subtitle = subtitle
            self.artworkUrl = artworkUrl
            self.type = type
            self.videoId = videoId
            self.browseId = browseId
        }

        public init(from card: CatalogCard, type: SearchItemType = .song) {
            self.id = card.id
            self.title = card.title
            self.subtitle = card.subtitle
            self.artworkUrl = card.artworkUrl
            self.type = type
            self.videoId = card.videoId.isEmpty ? nil : card.videoId
            self.browseId = nil
        }

        public init(from track: CatalogTrack) {
            self.id = track.id
            self.title = track.title
            self.subtitle = "\(track.artist) • \(track.album)"
            self.artworkUrl = track.artworkUrl
            self.type = .song
            self.videoId = track.videoId.isEmpty ? nil : track.videoId
            self.browseId = nil
        }
    }

    // MARK: - Search Input & Scope
    @Published public var query: String = ""
    @Published public var selectedScope: SearchScope = .all
    @Published public private(set) var suggestions: [String] = []

    // MARK: - Search Results
    @Published public private(set) var searchResults: CategorizedSearchResults = .empty
    @Published public private(set) var isSearching: Bool = false
    @Published public private(set) var isSuggestionsLoading: Bool = false
    @Published public private(set) var topResult: SearchResultItem? = nil
    @Published public private(set) var songs: [CatalogTrack] = []
    @Published public private(set) var albums: [CatalogCard] = []
    @Published public private(set) var artists: [CatalogCard] = []
    @Published public private(set) var playlists: [CatalogCard] = []
    @Published public private(set) var errorMessage: String? = nil

    // MARK: - Recents & Bookmarks
    @Published public private(set) var recentSearches: [String] = []
    @Published public private(set) var pinnedBookmarks: [QuickBookmark] = []

    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>? = nil

    public init() {
        setupQueryDebouncing()
        bindSearchManager()
    }

    // MARK: - Query Debouncing & Autocomplete
    private func setupQueryDebouncing() {
        $query
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .removeDuplicates()
            .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
            .sink { [weak self] trimmedQuery in
                guard let self = self else { return }
                if trimmedQuery.isEmpty {
                    self.suggestions = []
                    self.clearResults()
                } else {
                    self.fetchSuggestions(for: trimmedQuery)
                }
            }
            .store(in: &cancellables)
    }

    public func fetchSuggestions(for input: String) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            self.suggestions = []
            return
        }

        isSuggestionsLoading = true
        Task { [weak self] in
            do {
                let fetched = try await YTMusicClient.shared.fetchSearchSuggestions(query: trimmed)
                guard let self = self else { return }
                await MainActor.run {
                    if self.query.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed {
                        self.suggestions = fetched
                    }
                    self.isSuggestionsLoading = false
                }
            } catch {
                guard let self = self else { return }
                await MainActor.run {
                    self.suggestions = []
                    self.isSuggestionsLoading = false
                }
            }
        }
    }

    // MARK: - Search Execution
    public func commitSearch(query: String) {
        self.query = query
        executeSearch(query: query)
    }
    public func executeSearch(query targetQueryInput: String? = nil) {
        executeSearch(query: targetQueryInput, filter: nil)
    }

    public func executeSearch(query targetQueryInput: String?, filter targetFilter: SearchFilter?) {
        searchTask?.cancel()
        let targetQuery = (targetQueryInput ?? self.query).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetQuery.isEmpty else { return }

        // Save to QuickSearchManager recents
        QuickSearchManager.shared.addRecentSearch(targetQuery)
        recentSearches = QuickSearchManager.shared.recentSearches

        searchTask?.cancel()
        searchTask = Task { @MainActor [weak self] in
            defer { self?.isSearching = false }
            guard let self = self, !Task.isCancelled else { return }
            self.isSearching = true
            self.errorMessage = nil

            do {
                let filter = targetFilter ?? self.selectedScope.filter
                guard !Task.isCancelled else { return }
                let response = try await YTMusicClient.shared.search(query: targetQuery, filter: filter)
                guard !Task.isCancelled else { return }

                var resolvedTop: SearchResultItem? = nil
                if let rawTop = response.topResult {
                    resolvedTop = SearchResultItem(from: rawTop, type: .song)
                } else if let firstSong = response.songs.first {
                    resolvedTop = SearchResultItem(from: firstSong)
                }

                let categorized = CategorizedSearchResults(
                    topResult: resolvedTop,
                    songs: response.songs,
                    albums: response.albums,
                    artists: response.artists,
                    playlists: response.playlists
                )

                guard !Task.isCancelled else { return }
                self.topResult = resolvedTop
                self.songs = response.songs
                self.albums = response.albums
                self.artists = response.artists
                self.playlists = response.playlists
                self.searchResults = categorized
            } catch {
                guard !Task.isCancelled else { return }
                self.errorMessage = error.localizedDescription
            }
        }
    }

    public func selectSuggestion(_ suggestion: String) {
        self.query = suggestion
        executeSearch(query: suggestion)
    }

    public func clearSearch() {
        searchTask?.cancel()
        searchTask = nil
        isSearching = false
        query = ""
        suggestions = []
        searchResults = .empty
        clearResults()
    }

    private func clearResults() {
        topResult = nil
        songs = []
        albums = []
        artists = []
        playlists = []
        searchResults = .empty
        errorMessage = nil
    }

    // MARK: - Bindings to QuickSearchManager
    private func bindSearchManager() {
        recentSearches = QuickSearchManager.shared.recentSearches
        pinnedBookmarks = QuickSearchManager.shared.pinnedBookmarks

        QuickSearchManager.shared.$recentSearches
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.recentSearches = $0 }
            .store(in: &cancellables)

        QuickSearchManager.shared.$pinnedBookmarks
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.pinnedBookmarks = $0 }
            .store(in: &cancellables)
    }
}
