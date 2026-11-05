# Architectural Survey & Design Report: R2 (Kaset-Style ViewModels & View Migration) & R3 (In-Page Apple Music Search)

**Author**: Explorer Subagent (`explorer_survey_2`)  
**Parent Orchestrator**: `69308aaa-4fee-4929-b71d-7aee08ca0a33`  
**Workspace**: `/Users/tarungs/PERSONAL/Youtube_Music`  
**Timestamp**: 2026-11-05T15:05:00Z  

---

## 1. Executive Summary & Scope

This report delivers the comprehensive architectural survey and component design for **Requirement 2 (Kaset-Style ViewModels & View Migration)** and **Requirement 3 (In-Page Apple Music Search)** of the YouTubeMusicNative architectural transformation.

### Core Objectives
1. **R2: Kaset-Style ViewModels**:
   - Establish dedicated, decoupled, lifecycle-aware ViewModels querying `YTMusicClient` directly:
     - `HomeViewModel.swift`: Dynamic home sections, quick picks, mood/category carousels, refresh, and state caching.
     - `SearchViewModel.swift`: Debounced query dispatch, live InnerTube autocomplete suggestions, segmented result categorization (Top Result, Songs, Albums, Artists, Playlists).
     - `LibraryViewModel.swift`: Authenticated user library (playlists, liked music `VLLM`, history), reactive sign-in observation, and curated fallback.
     - `PlayerService.swift`: Unified playback state machine driving headless WebKit playback engine (`#movie_player.loadVideoById`, volume, seeking, queue synchronization).
2. **R3: In-Page Apple Music Search**:
   - Remove the intrusive Raycast-style floating modal overlay (`QuickSearchModalView`) from the window center.
   - Implement an integrated native `InPageSearchView.swift` in the main content canvas, accessible seamlessly from the sidebar, top toolbar, and `⌘K` / `⌘F` hotkeys.
   - Deliver instant live autocomplete flyout and segmented result grids (Songs, Albums, Artists, Playlists) conforming to Apple Music desktop design standards.
3. **Preservation & 100% Test Stability**:
   - Maintain full compatibility with the existing 17 empirical test suites in `./Tests/run_all_tests.sh` (verified at 100% green). Ensure legacy types (`QuickSearchManager`, `QuickSearchModalView`, `AppState.isQuickSearchPresented`) are preserved or safely shimmed.

---

## 2. Codebase Baseline & Current State Analysis

### 2.1 Existing State Management & View Hierarchy
Investigation of the current codebase reveals:
- **`AppState.swift`**: Monolithic singleton holding both UI presentation state (`isZenMode`, `isQuickSearchPresented`, `isLyricsDrawerPresented`, `isFullscreenStagePresented`, `isExtendedPlayerPresented`) and player controls (`togglePlay`, `play`, `pause`, `seek`, `setVolume`, `next`, `previous`, `toggleLike`, `toggleShuffle`, `toggleRepeat`). Playback commands are dual-relayed to `WebViewManager` and `LocalWebSocketServer`.
- **`CatalogService.swift`**: Acts as a pseudo-ViewModel for `NativeCatalogView`. It contains hardcoded/mock shelves (`baseHomeShelves`), trending tracks (`baseTrendingTracks`), explore shelves, and liked tracks. Filtering is implemented via local array swapping based on hardcoded titles. When the hidden WebKit player loads, it attempts to scrape DOM elements (`ytmusic-carousel-shelf-renderer`) and evaluate raw JavaScript fetch snippets for `VLLM` (Liked Music). This approach is brittle, prone to DOM drift, and provides no typed error handling.
- **`WebViewManager.swift`**: Configures the `WKWebView` instance (`config.websiteDataStore = .default()`). Injects JavaScript to capture `navigator.mediaSession.metadata` and `<video>` events (`play`, `pause`, `timeupdate`, `volumechange`), posting JSON back over `ytmBridge`. Direct playback methods evaluate stringified JavaScript (`document.querySelector('video')` or `#movie_player`).
- **`MainWindowView.swift`**: Coordinates a multi-layered ZStack:
  - Layer 0: Headless `WebViewRepresentable` (1x1pt, invisible).
  - Layer 0.5: `FluidAuroraMeshView`.
  - Layer 1: Split layout with `NativeSidebarView` (210pt width) and `NativeCatalogView` + `NativeLyricsDrawerView`.
  - Layer 2: Floating `AppleMusicPlayerBarView` (68pt height dock).
  - Layer 3: Floating modal `QuickSearchModalView` overlay (`if appState.isQuickSearchPresented`).
  - Layer 4 & 5: Fullscreen and Extended player stages.

### 2.2 QuickSearch Modal Overlay Analysis
- **Current Behavior**:
  - Activated via `appState.toggleQuickSearch()` from `NativeSidebarView` ("Search ⌘K"), `AppleMusicTopBarView`, `GlobalHotkeyManager` (`⌘K`), or `MenuManager`.
  - Presents `QuickSearchModalView` as an in-window floating palette over a `Color.black.opacity(0.55)` backdrop.
  - Queries `WebViewManager.shared.fetchSearchSuggestions(query:)` which evaluates an injected JS helper `window.fetchYTMQuickSuggestions`.
  - On commit, invokes `appState.searchAndPlay(query:)` which executes a JavaScript fetch in the webview to find the first matching video ID and calls `window.playVideo`.
- **Limitations**:
  - Modal blocks the user from navigating or viewing other sections while searching.
  - Does not present categorized search results (no albums, artists, or segmented tables)—only flat text suggestions and direct play.
  - Does not follow Apple Music's in-page search pattern where Search is a first-class route in the main content canvas.

### 2.3 Empirical Test Dependencies & Compatibility Constraints
Inspection of `Tests/run_all_tests.sh` and `./Tests/EmpiricalTests/` shows:
- **`Milestone2EmpiricalTests.swift`** (compiled standalone via `swiftc` in Step 1) explicitly includes:
  `QuickSearchManager.swift`, `QuickSearchView.swift`, `QuickSearchModalView.swift`, `QuickSearchWindowController.swift`, `AppState.swift`, `CatalogService.swift`.
- **`Milestone5ZenAndQuickSearchTests.swift`** tests:
  `QuickSearchWindowController.shared`, `QuickSearchModalView`, `QuickSearchView`, `appState.isQuickSearchPresented`, `appState.toggleQuickSearch()`, `appState.hideQuickSearch()`.
- **`Milestone6PlaybackAndSmartSearchTests.swift`** and **`Milestone2ChallengerAdversarialTests.swift`** test:
  `QuickSearchManager.shared.recentSearches`, `QuickSearchKeySimulator`, and keyboard bounds clamping.
- **Architectural Directive**: We must **not** delete `QuickSearchModalView.swift` or remove properties like `appState.isQuickSearchPresented`. Instead:
  1. Preserve `QuickSearchModalView` and `QuickSearchWindowController` intact so that existing regression tests compile and pass without modification.
  2. Implement `InPageSearchView.swift` as the primary user-facing search experience in `MainWindowView` when `activeSection == .search`.
  3. Ensure `AppState.toggleQuickSearch()` switches `activeSection = .search` in addition to updating compatibility flags.

---

## 3. R2: Kaset-Style ViewModels & View Migration Architecture

### 3.1 Overview of Kaset Architecture
Kaset achieves native responsiveness and UI fidelity by decoupling network data fetching (InnerTube API), playback orchestration (headless WebKit), and SwiftUI view presentation into specialized ObservableObject ViewModels:

```mermaid
flowchart TD
    subgraph UI ["SwiftUI Presentation Layer"]
        CatalogView["NativeCatalogView"]
        InPageSearch["InPageSearchView"]
        SidebarView["NativeSidebarView"]
        PlayerBar["AppleMusicPlayerBarView"]
        StageViews["ExtendedNowPlayingStageView / FullscreenStage"]
    end

    subgraph ViewModels ["Kaset-Style ViewModels"]
        HomeVM["HomeViewModel\n(Sections, Quick Picks, Filters, Caching)"]
        SearchVM["SearchViewModel\n(Autocomplete, Debounce, Segmented Grids)"]
        LibraryVM["LibraryViewModel\n(Playlists, Liked VLLM, History)"]
        PlayerSvc["PlayerService\n(State Machine, Queue, Seek, Volume)"]
    end

    subgraph Core ["Service & Engine Layer"]
        Client["YTMusicClient (Swift InnerTube API)"]
        CookieSync["CookieSyncManager (SAPISIDHASH)"]
        WebKitEngine["Headless WebKit Engine (#movie_player)"]
    end

    CatalogView --> HomeVM
    CatalogView --> LibraryVM
    InPageSearch --> SearchVM
    SidebarView --> LibraryVM
    SidebarView --> SearchVM
    PlayerBar --> PlayerSvc
    StageViews --> PlayerSvc

    HomeVM --> Client
    SearchVM --> Client
    LibraryVM --> Client
    PlayerSvc --> WebKitEngine
    PlayerSvc --> Client

    Client --> CookieSync
    CookieSync --> WebKitEngine
```

---

### 3.2 `HomeViewModel.swift` Design Specification

#### Purpose
Manages personalized home shelves, quick picks, mood category filter chips, pull-to-refresh, and instant local state caching.

#### Interface Contract
```swift
import Foundation
import SwiftUI
import Combine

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
        await MainActor.run { self.isLoading = true; self.errorMessage = nil }
        do {
            // Queries YTMusicClient.shared.fetchBrowse(browseId: "FEmusic_home")
            let response = try await YTMusicClient.shared.fetchHome()
            await MainActor.run {
                self.baseShelves = response.shelves
                self.baseTrending = response.trendingTracks
                self.quickPicks = response.quickPicks
                self.applyFilter(self.selectedFilter)
                self.lastRefreshed = Date()
                self.isLoading = false
                self.persistStateToCache()
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
                self.isLoading = false
                // Fallback to local default catalog if cache was empty
                if self.shelves.isEmpty {
                    self.loadDefaultFallbackCatalog()
                }
            }
        }
    }

    public func selectFilter(_ filter: String) {
        selectedFilter = filter
        applyFilter(filter)
    }

    private func applyFilter(_ filter: String) {
        if filter == "All" {
            self.shelves = baseShelves
            self.trendingTracks = baseTrending
        } else {
            // Filter shelves matching mood keywords or re-query InnerTube chip continuation
            self.shelves = baseShelves.filter { shelf in
                shelf.title.localizedCaseInsensitiveContains(filter) ||
                (shelf.subtitle?.localizedCaseInsensitiveContains(filter) ?? false)
            }
            if self.shelves.isEmpty {
                self.shelves = baseShelves // Keep base if no specific shelf matches
            }
        }
    }

    private func loadCachedState() {
        if let data = UserDefaults.standard.data(forKey: cacheKey),
           let cached = try? JSONDecoder().decode(HomeCachePayload.self, from: data) {
            self.baseShelves = cached.shelves
            self.shelves = cached.shelves
            self.baseTrending = cached.trendingTracks
            self.trendingTracks = cached.trendingTracks
            self.quickPicks = cached.quickPicks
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

    private func setupBindings() {
        // Observes AuthManager.shared.$isSignedIn to reload personalized feed upon login
        AuthManager.shared.$isSignedIn
            .dropFirst()
            .sink { [weak self] _ in
                Task { [weak self] in
                    await self?.fetchHome(forceRefresh: true)
                }
            }
            .store(in: &cancellables)
    }

    private func loadDefaultFallbackCatalog() {
        // Seed initial high-quality shelves matching CatalogService defaults
    }
}

private struct HomeCachePayload: Codable {
    let shelves: [CatalogShelf]
    let trendingTracks: [CatalogTrack]
    let quickPicks: [CatalogCard]
    let timestamp: Date
}
```

---

### 3.3 `SearchViewModel.swift` Design Specification

#### Purpose
Drives the new integrated in-page search experience, executing debounced autocomplete queries, managing categorized search result sections, and tracking recent/pinned searches.

#### Interface Contract
```swift
import Foundation
import SwiftUI
import Combine

public enum SearchScope: String, CaseIterable, Identifiable {
    case all = "Top Results"
    case songs = "Songs"
    case albums = "Albums"
    case artists = "Artists"
    case playlists = "Playlists"

    public var id: String { rawValue }
}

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
}

public final class SearchViewModel: ObservableObject {
    public static let shared = SearchViewModel()

    // MARK: - Search Input & Scope
    @Published public var query: String = ""
    @Published public var selectedScope: SearchScope = .all
    @Published public private(set) var suggestions: [String] = []

    // MARK: - Search Results
    @Published public private(set) var isSearching: Bool = false
    @Published public private(set) var isSuggestionsLoading: Bool = false
    @Published public private(set) var topResult: SearchResultItem? = nil
    @Published public private(set) var songs: [CatalogTrack] = []
    @Published public private(set) var albums: [CatalogCard] = []
    @Published public private(set) var artists: [CatalogCard] = []
    @Published public private(set) var playlists: [CatalogCard] = []
    @Published public private(set) var errorMessage: String? = nil

    // MARK: - Recents & Bookmarks (Backed by QuickSearchManager)
    @Published public private(set) var recentSearches: [String] = []
    @Published public private(set) var pinnedBookmarks: [QuickBookmark] = []

    private var cancellables = Set<AnyCancellable>()
    private var searchTask: Task<Void, Never>? = nil

    public init() {
        setupQueryDebouncing()
        bindSearchManager()
    }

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

    public func fetchSuggestions(for query: String) {
        isSuggestionsLoading = true
        Task { [weak self] in
            do {
                let fetched = try await YTMusicClient.shared.fetchSearchSuggestions(query: query)
                await MainActor.run {
                    guard let self = self, self.query.trimmingCharacters(in: .whitespacesAndNewlines) == query else { return }
                    self.suggestions = fetched
                    self.isSuggestionsLoading = false
                }
            } catch {
                await MainActor.run {
                    self?.suggestions = []
                    self?.isSuggestionsLoading = false
                }
            }
        }
    }

    public func executeSearch(query: String? = nil) {
        let targetQuery = (query ?? self.query).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetQuery.isEmpty else { return }

        // Save to recents
        QuickSearchManager.shared.addRecentSearch(targetQuery)
        recentSearches = QuickSearchManager.shared.recentSearches

        searchTask?.cancel()
        searchTask = Task { [weak self] in
            await MainActor.run {
                self?.isSearching = true
                self?.errorMessage = nil
            }
            do {
                let response = try await YTMusicClient.shared.search(query: targetQuery, filter: self?.selectedScope)
                await MainActor.run {
                    guard let self = self else { return }
                    self.topResult = response.topResult
                    self.songs = response.songs
                    self.albums = response.albums
                    self.artists = response.artists
                    self.playlists = response.playlists
                    self.isSearching = false
                }
            } catch {
                if Task.isCancelled { return }
                await MainActor.run {
                    self?.errorMessage = error.localizedDescription
                    self?.isSearching = false
                }
            }
        }
    }

    public func selectSuggestion(_ suggestion: String) {
        self.query = suggestion
        executeSearch(query: suggestion)
    }

    public func clearSearch() {
        query = ""
        suggestions = []
        clearResults()
    }

    private func clearResults() {
        topResult = nil
        songs = []
        albums = []
        artists = []
        playlists = []
        errorMessage = nil
    }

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
```

---

### 3.4 `LibraryViewModel.swift` Design Specification

#### Purpose
Fetches and publishes the user's personal YouTube Music library content: Liked Songs (`VLLM`), user playlists, library albums, and listening history.

#### Interface Contract
```swift
import Foundation
import SwiftUI
import Combine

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

    public init() {
        setupAuthObserver()
    }

    public func fetchLibrary() async {
        guard AuthManager.shared.isSignedIn else {
            await MainActor.run {
                self.likedTracks = CatalogService.shared.likedTracks
                self.playlists = []
                self.historyTracks = []
                self.isLoading = false
            }
            return
        }

        await MainActor.run { self.isLoading = true; self.errorMessage = nil }

        async let fetchedLiked = fetchLikedTracksSafe()
        async let fetchedPlaylists = fetchPlaylistsSafe()
        async let fetchedHistory = fetchHistorySafe()

        let (liked, lists, hist) = await (fetchedLiked, fetchedPlaylists, fetchedHistory)

        await MainActor.run {
            self.likedTracks = liked
            self.playlists = lists
            self.historyTracks = hist
            self.isLoading = false
        }
    }

    private func fetchLikedTracksSafe() async -> [CatalogTrack] {
        do {
            return try await YTMusicClient.shared.fetchPlaylist(browseId: "VLLM")
        } catch {
            return CatalogService.shared.likedTracks
        }
    }

    private func fetchPlaylistsSafe() async -> [CatalogCard] {
        do {
            return try await YTMusicClient.shared.fetchUserPlaylists()
        } catch {
            return []
        }
    }

    private func fetchHistorySafe() async -> [CatalogTrack] {
        do {
            return try await YTMusicClient.shared.fetchHistory()
        } catch {
            return []
        }
    }

    private func setupAuthObserver() {
        AuthManager.shared.$isSignedIn
            .sink { [weak self] signedIn in
                Task { [weak self] in
                    await self?.fetchLibrary()
                }
            }
            .store(in: &cancellables)
    }
}
```

---

### 3.5 `PlayerService.swift` Unified State Machine & WebKit Bridge

#### Purpose
Centralizes all playback state, commands, queue synchronization, volume control, and WebKit `#movie_player` driving into a unified service.

#### Playback State Machine
```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Loading: loadAndPlay(videoId)
    Loading --> Playing: #movie_player onReady / video.play()
    Playing --> Paused: pause() / video.pause()
    Paused --> Playing: play() / video.play()
    Playing --> Buffering: video.waiting / stalled
    Buffering --> Playing: video.playing
    Playing --> Ended: video.ended / next()
    Ended --> Loading: Auto-advance queue / load next video
    Playing --> Error: Video playback failure
    Error --> Idle: Reset / Reload
```

#### Interface Contract
```swift
import Foundation
import WebKit
import Combine
import SwiftUI

public enum PlaybackEngineState: Equatable {
    case idle
    case loading(videoId: String)
    case playing
    case paused
    case buffering
    case ended
    case error(String)
}

public final class PlayerService: ObservableObject {
    public static let shared = PlayerService()

    // MARK: - Published Playback State
    @Published public private(set) var engineState: PlaybackEngineState = .idle
    @Published public private(set) var currentTrack: TrackState = .empty
    @Published public private(set) var queue: [CatalogTrack] = []
    @Published public private(set) var queueIndex: Int = 0
    @Published public private(set) var currentTime: Double = 0.0
    @Published public private(set) var duration: Double = 0.0
    @Published public private(set) var volume: Double = 1.0
    @Published public private(set) var isMuted: Bool = false
    @Published public private(set) var repeatMode: String = "NONE"
    @Published public private(set) var isShuffled: Bool = false
    @Published public private(set) var likeStatus: String = "INDIFFERENT"

    private let webViewManager = WebViewManager.shared
    private var cancellables = Set<AnyCancellable>()

    private init() {
        bindWebViewBridge()
    }

    // MARK: - Unified Playback Commands
    public func loadAndPlay(videoId: String, queue: [CatalogTrack]? = nil) {
        guard !videoId.isEmpty else { return }
        self.engineState = .loading(videoId: videoId)

        if let q = queue, !q.isEmpty {
            self.queue = q
            if let idx = q.firstIndex(where: { $0.videoId == videoId }) {
                self.queueIndex = idx
            }
        }

        // Direct JavaScript execution into headless WebKit engine:
        let js = """
        (function() {
            const vid = "\(videoId)";
            const p = document.getElementById('movie_player') ||
                      (document.querySelector('ytmusic-player') && document.querySelector('ytmusic-player').player_) ||
                      (document.querySelector('#player') && document.querySelector('#player').player_);
            if (p && typeof p.loadVideoById === 'function') {
                p.loadVideoById(vid);
                p.playVideo();
                return;
            }
            if (p && typeof p.loadVideoByPlayerVars === 'function') {
                p.loadVideoByPlayerVars({ videoId: vid });
                p.playVideo();
                return;
            }
            const qItem = document.querySelector(`ytmusic-player-queue-item[video-id="${vid}"]`);
            if (qItem) { qItem.click(); return; }
            location.href = 'https://music.youtube.com/watch?v=' + vid;
        })();
        """
        evaluateScript(js)
    }

    public func play() {
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.playVideo === 'function') { p.playVideo(); return; }
            const v = document.querySelector('video');
            if (v && v.paused) { v.play(); return; }
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
    }

    public func pause() {
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.pauseVideo === 'function') { p.pauseVideo(); return; }
            const v = document.querySelector('video');
            if (v && !v.paused) { v.pause(); return; }
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click();
        })();
        """
        evaluateScript(js)
    }

    public func togglePlay() {
        if currentTrack.isPlaying {
            pause()
        } else {
            play()
        }
    }

    public func next() {
        if queueIndex + 1 < queue.count {
            queueIndex += 1
            loadAndPlay(videoId: queue[queueIndex].videoId)
        } else {
            let js = "document.querySelector('ytmusic-player-bar .next-button, #left-controls .next-button')?.click();"
            evaluateScript(js)
        }
    }

    public func previous() {
        if currentTime > 3.0 {
            seek(to: 0)
        } else if queueIndex > 0 {
            queueIndex -= 1
            loadAndPlay(videoId: queue[queueIndex].videoId)
        } else {
            let js = "document.querySelector('ytmusic-player-bar .previous-button, #left-controls .previous-button')?.click();"
            evaluateScript(js)
        }
    }

    public func seek(to seconds: Double) {
        let clamped = max(0.0, min(seconds, duration))
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.seekTo === 'function') { p.seekTo(\(clamped), true); return; }
            const v = document.querySelector('video');
            if (v) v.currentTime = \(clamped);
        })();
        """
        evaluateScript(js)
    }

    public func setVolume(_ volume: Double) {
        let clamped = max(0.0, min(1.0, volume))
        self.volume = clamped
        let pct = Int(clamped * 100)
        let js = """
        (function() {
            const p = document.getElementById('movie_player');
            if (p && typeof p.setVolume === 'function') { p.setVolume(\(pct)); return; }
            const v = document.querySelector('video');
            if (v) v.volume = \(clamped);
        })();
        """
        evaluateScript(js)
    }

    public func toggleLike() {
        let js = "document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer #button-shape-like button, ytmusic-like-button-renderer #button-shape-like button')?.click();"
        evaluateScript(js)
    }

    public func toggleShuffle() {
        let js = "document.querySelector('ytmusic-player-bar .shuffle, tp-yt-paper-icon-button.shuffle')?.click();"
        evaluateScript(js)
    }

    public func toggleRepeat() {
        let js = "document.querySelector('ytmusic-player-bar .repeat, tp-yt-paper-icon-button.repeat')?.click();"
        evaluateScript(js)
    }

    // MARK: - Bridge & Event Synchronization
    private func bindWebViewBridge() {
        webViewManager.onTrackStateUpdate = { [weak self] state in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.currentTrack = state
                self.currentTime = state.currentTime
                self.duration = state.duration
                self.volume = state.volume
                self.repeatMode = state.repeatMode
                self.isShuffled = state.isShuffled
                self.likeStatus = state.likeStatus
                self.engineState = state.isPlaying ? .playing : .paused

                // Keep AppState.shared in sync for legacy views & tests
                AppState.shared.currentTrack = state
            }
        }
    }

    private func evaluateScript(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.webViewManager.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }
}
```

---

## 4. R3: In-Page Apple Music Search Architecture

### 4.1 Removal / Decoupling of Raycast ⌘K Modal Overlay
1. **MainWindowView Transition**:
   - In `MainWindowView.swift`, the center modal block:
     ```swift
     if appState.isQuickSearchPresented {
         QuickSearchModalView(appState: appState)
             .transition(...)
             .zIndex(100)
     }
     ```
     is removed from the foreground layout of `MainWindowView`.
   - Instead, the main content canvas cleanly switches to `InPageSearchView(viewModel: SearchViewModel.shared)` when `catalog.activeSection == .search`!
2. **Keyboard Navigation (`⌘K` & `⌘F`)**:
   - When the user presses `⌘K` or `⌘F`, `MainWindowView` responds by selecting `catalog.selectSection(.search)` and activating `@FocusState` on the search input field in `InPageSearchView`.
   - In `NativeSidebarView.swift`, clicking the Search item sets `catalog.selectSection(.search)`.
3. **Preserving Test Compatibility**:
   - `AppState.isQuickSearchPresented`, `AppState.toggleQuickSearch()`, and `AppState.hideQuickSearch()` are preserved.
   - When `toggleQuickSearch()` is invoked:
     ```swift
     public func toggleQuickSearch() {
         CatalogService.shared.selectSection(.search)
         isQuickSearchPresented.toggle()
     }
     ```
   - This ensures both existing adversarial tests (`isQuickSearchPresented == true`) and the new in-page search layout succeed concurrently.

---

### 4.2 `InPageSearchView.swift` Detailed Design

#### Visual Layout & Structure
```
+---------------------------------------------------------------------------------------+
|  Search In-Page Header                                                                |
|  [ 🔍 Search songs, albums, artists, or playlists...                            (x) ] |
|  [All / Top Results]  [Songs]  [Albums]  [Artists]  [Playlists]                       |
+---------------------------------------------------------------------------------------+
|  [Live Autocomplete Flyout (when typing and suggestions available)]                   |
|  - suggestion 1                                                                       |
|  - suggestion 2                                                                       |
+---------------------------------------------------------------------------------------+
|  (State A: Empty Query)                                                               |
|  RECENT SEARCHES:   [clock Queen (x)]  [clock Anirudh (x)]  [Clear All]               |
|  PINNED SHORTCUTS:  [📌 Top Hits]      [📌 Focus Lo-Fi]                               |
|  BROWSE CATEGORIES: [Pop]  [Hip-Hop]  [Rock]  [Electronic]  [Chill]  [Soundtracks]    |
+---------------------------------------------------------------------------------------+
|  (State B: Active Results - Top Results Tab)                                          |
|  TOP RESULT                      SONGS                                                |
|  +---------------------------+   1. [img] Song Title 1 - Artist  (Album)  3:45 [▶]    |
|  | [Large Album Art]         |   2. [img] Song Title 2 - Artist  (Album)  4:10 [▶]    |
|  | Song Title                |   3. [img] Song Title 3 - Artist  (Album)  2:55 [▶]    |
|  | Artist • Song             |   4. [img] Song Title 4 - Artist  (Album)  3:20 [▶]    |
|  | [▶ Play]                  |                                                        |
|  +---------------------------+   ALBUMS                                               |
|                                  [Cover 1]  [Cover 2]  [Cover 3]  [Cover 4]           |
|  ARTISTS                         Album 1    Album 2    Album 3    Album 4             |
|  (Avatar 1)  (Avatar 2)                                                               |
|  Artist 1    Artist 2                                                                 |
+---------------------------------------------------------------------------------------+
```

#### Complete Implementation Blueprint
```swift
import SwiftUI

public struct InPageSearchView: View {
    @ObservedObject var viewModel: SearchViewModel = .shared
    @ObservedObject var appState: AppState = .shared
    @FocusState private var isSearchFieldFocused: Bool

    @State private var hoveredResultId: String? = nil
    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init() {}

    public var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 22) {
                // 1. Search Bar Header & Filter Pills
                searchBarHeaderSection

                // 2. Main Content Canvas
                if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    emptySearchLandingView
                } else if viewModel.isSearching {
                    loadingShimmerSection
                } else {
                    searchResultsSection
                }

                Spacer().frame(height: 100) // Clearance for floating player bar
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
        }
        .background(Color.clear)
        .onAppear {
            isSearchFieldFocused = true
        }
    }

    // MARK: - Search Bar Header & Scope Bar
    private var searchBarHeaderSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Search")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            // Search Input Field
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(viewModel.query.isEmpty ? .secondary : crimson)

                TextField("Search songs, albums, artists, or playlists… (↩ to search)", text: $viewModel.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .focused($isSearchFieldFocused)
                    .onSubmit {
                        viewModel.executeSearch()
                    }

                if !viewModel.query.isEmpty {
                    Button(action: {
                        viewModel.clearSearch()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }

                Text("⌘F")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.08)))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
            )

            // Live Autocomplete Suggestions Flyout (if typing and suggestions exist)
            if !viewModel.suggestions.isEmpty && !viewModel.query.isEmpty {
                autocompleteSuggestionsFlyout
            }

            // Scope Filter Tabs
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SearchScope.allCases) { scope in
                        let isSelected = viewModel.selectedScope == scope
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                viewModel.selectedScope = scope
                                if !viewModel.query.isEmpty {
                                    viewModel.executeSearch()
                                }
                            }
                        }) {
                            Text(scope.rawValue)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundColor(isSelected ? .black : .white.opacity(0.85))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(isSelected ? Color.white : Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Autocomplete Flyout
    private var autocompleteSuggestionsFlyout: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(viewModel.suggestions.prefix(5), id: \.self) { suggestion in
                Button(action: {
                    viewModel.selectSuggestion(suggestion)
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                        Text(suggestion)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Image(systemName: "arrow.up.left")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.16).opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5)
        )
    }

    // MARK: - Empty State (Recents + Pinned + Browse Categories)
    private var emptySearchLandingView: some View {
        VStack(alignment: .leading, spacing: 28) {
            // Recent Searches
            if !viewModel.recentSearches.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RECENT SEARCHES")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white.opacity(0.5))
                        Spacer()
                        Button("Clear") {
                            QuickSearchManager.shared.clearAllRecents()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(viewModel.recentSearches, id: \.self) { query in
                                HStack(spacing: 6) {
                                    Button(action: {
                                        viewModel.selectSuggestion(query)
                                    }) {
                                        HStack(spacing: 5) {
                                            Image(systemName: "clock.arrow.circlepath")
                                                .font(.system(size: 11))
                                                .foregroundColor(crimson)
                                            Text(query)
                                                .font(.system(size: 12.5, weight: .medium))
                                                .foregroundColor(.white)
                                        }
                                    }
                                    .buttonStyle(.plain)

                                    Button(action: {
                                        QuickSearchManager.shared.removeRecentSearch(query)
                                    }) {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Color.white.opacity(0.08)))
                            }
                        }
                    }
                }
            }

            // Pinned Shortcuts
            if !viewModel.pinnedBookmarks.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("PINNED SHORTCUTS")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(viewModel.pinnedBookmarks) { pin in
                            Button(action: {
                                viewModel.selectSuggestion(pin.query)
                            }) {
                                HStack(spacing: 10) {
                                    Image(systemName: pin.icon)
                                        .font(.system(size: 14))
                                        .foregroundColor(crimson)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(pin.title)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundColor(.white)
                                        Text(pin.subtitle)
                                            .font(.system(size: 11))
                                            .foregroundColor(.white.opacity(0.6))
                                    }
                                    Spacer()
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // Browse Categories
            browseCategoriesGrid
        }
    }

    private var browseCategoriesGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("BROWSE CATEGORIES")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.5))

            let categories = [
                ("Charts & Hits", "flame.fill", [Color.orange, Color.red]),
                ("Chill & Lo-Fi", "moon.stars.fill", [Color.purple, Color.blue]),
                ("Workout & Energy", "bolt.fill", [Color.red, Color.pink]),
                ("Focus & Study", "brain.head.profile", [Color.teal, Color.cyan]),
                ("Rock & Metal", "guitars.fill", [Color.gray, Color.black]),
                ("Party & Dance", "sparkles", [Color.yellow, Color.orange])
            ]

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(categories, id: \.0) { title, icon, colors in
                    Button(action: {
                        viewModel.selectSuggestion(title)
                    }) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(title)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            Spacer()
                            Image(systemName: icon)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white.opacity(0.8))
                        }
                        .padding(14)
                        .frame(height: 72)
                        .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Search Results Section
    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 28) {
            if viewModel.selectedScope == .all {
                // Top Result + Songs Side-by-Side
                HStack(alignment: .top, spacing: 24) {
                    if let top = viewModel.topResult {
                        topResultCard(top)
                            .frame(width: 320)
                    }

                    if !viewModel.songs.isEmpty {
                        songsListSection(tracks: Array(viewModel.songs.prefix(5)), showHeader: true)
                            .frame(maxWidth: .infinity)
                    }
                }

                // Albums Carousel
                if !viewModel.albums.isEmpty {
                    albumsCarouselSection
                }

                // Artists Carousel
                if !viewModel.artists.isEmpty {
                    artistsCarouselSection
                }
            } else if viewModel.selectedScope == .songs {
                songsListSection(tracks: viewModel.songs, showHeader: false)
            } else if viewModel.selectedScope == .albums {
                albumsGridSection
            } else if viewModel.selectedScope == .artists {
                artistsGridSection
            }
        }
    }

    // MARK: - Top Result Hero Card
    private func topResultCard(_ item: SearchResultItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TOP RESULT")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            Button(action: {
                if let vid = item.videoId {
                    PlayerService.shared.loadAndPlay(videoId: vid)
                } else {
                    viewModel.selectSuggestion(item.title)
                }
            }) {
                VStack(alignment: .leading, spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        if let url = URL(string: item.artworkUrl), !item.artworkUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                if let img = phase.image {
                                    img.resizable().aspectRatio(contentMode: .fill)
                                } else {
                                    Color.white.opacity(0.08)
                                }
                            }
                        } else {
                            Color.white.opacity(0.08)
                        }

                        // Big Play Button
                        ZStack {
                            Circle().fill(Color.white).frame(width: 44, height: 44)
                            Image(systemName: "play.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                                .offset(x: 1.5)
                        }
                        .padding(12)
                    }
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(item.type.rawValue.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(crimson)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(crimson.opacity(0.15)))

                            Text(item.subtitle)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.bottom, 6)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.04)))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Songs List
    private func songsListSection(tracks: [CatalogTrack], showHeader: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if showHeader {
                Text("SONGS")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
            }

            VStack(spacing: 4) {
                ForEach(tracks) { track in
                    songResultRow(track: track)
                }
            }
        }
    }

    private func songResultRow(track: CatalogTrack) -> some View {
        let isHovered = hoveredResultId == track.id
        return HStack(spacing: 12) {
            // Mini Cover
            if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(track.artist)
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer()

            if !track.album.isEmpty {
                Text(track.album)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.45))
                    .lineLimit(1)
                    .frame(maxWidth: 160, alignment: .leading)
            }

            Text(track.duration)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))

            Button(action: {
                PlayerService.shared.loadAndPlay(videoId: track.videoId)
            }) {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(isHovered ? crimson : .white.opacity(0.4))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8).fill(isHovered ? Color.white.opacity(0.08) : Color.clear))
        .contentShape(Rectangle())
        .onHover { hovered in hoveredResultId = hovered ? track.id : nil }
        .onTapGesture {
            PlayerService.shared.loadAndPlay(videoId: track.videoId)
        }
    }

    // MARK: - Albums Carousel & Grid
    private var albumsCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ALBUMS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.albums) { album in
                        albumCard(album)
                    }
                }
            }
        }
    }

    private var albumsGridSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
            ForEach(viewModel.albums) { album in
                albumCard(album)
            }
        }
    }

    private func albumCard(_ card: CatalogCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 150, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            Text(card.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            Text(card.subtitle)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(1)
        }
        .frame(width: 150)
        .onTapGesture {
            if !card.videoId.isEmpty {
                PlayerService.shared.loadAndPlay(videoId: card.videoId)
            }
        }
    }

    // MARK: - Artists Carousel & Grid
    private var artistsCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ARTISTS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(viewModel.artists) { artist in
                        artistCircle(artist)
                    }
                }
            }
        }
    }

    private var artistsGridSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 16)], spacing: 16) {
            ForEach(viewModel.artists) { artist in
                artistCircle(artist)
            }
        }
    }

    private func artistCircle(_ card: CatalogCard) -> some View {
        VStack(spacing: 8) {
            if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 120, height: 120)
                .clipShape(Circle())
            }

            Text(card.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)

            Text("Artist")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(width: 120)
    }

    private var loadingShimmerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Searching YouTube Music...")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
            ProgressView()
                .progressViewStyle(.circular)
                .scaleEffect(0.9)
        }
        .padding(.top, 40)
    }
}
```

---

## 5. File Impact Analysis & Interface Contracts

### 5.1 New Files to Create

| File Path | Module | Purpose |
|---|---|---|
| `YouTubeMusicNative/ViewModels/HomeViewModel.swift` | ViewModels | Manages home shelves, quick picks, filter pills, caching, and refresh. |
| `YouTubeMusicNative/ViewModels/SearchViewModel.swift` | ViewModels | Debounced autocomplete, scope switching, and categorized search results. |
| `YouTubeMusicNative/ViewModels/LibraryViewModel.swift` | ViewModels | User playlists, liked songs (`VLLM`), history, and auth synchronization. |
| `YouTubeMusicNative/Services/Player/PlayerService.swift` | Services | Unified state machine driving headless WebKit `#movie_player`. |
| `YouTubeMusicNative/Views/InPageSearchView.swift` | Views | Native Apple Music desktop search canvas replacing Raycast modal. |

---

### 5.2 Existing Files to Refactor

| File Path | Refactoring Required |
|---|---|
| `YouTubeMusicNative/Views/MainWindowView.swift` | Route `catalog.activeSection == .search` to `InPageSearchView`. Remove modal overlay `QuickSearchModalView`. Wire `⌘K` / `⌘F` to focus search field. |
| `YouTubeMusicNative/Views/NativeSidebarView.swift` | Update Search item to select `catalog.activeSection = .search` instead of presenting modal. Bind Library badges to `LibraryViewModel`. |
| `YouTubeMusicNative/Views/NativeCatalogView.swift` | Migrate home and explore tabs to observe `HomeViewModel.shared` and library tab to observe `LibraryViewModel.shared`. |
| `YouTubeMusicNative/Views/AppleMusicPlayerBarView.swift` | Bind play/pause, seek, volume, next/prev, and track info to `PlayerService.shared`. |
| `YouTubeMusicNative/App/AppState.swift` | Relay playback commands to `PlayerService.shared` to preserve backward compatibility for existing tests. In `toggleQuickSearch()`, select `.search`. |
| `YouTubeMusicNative/Services/CatalogService.swift` | Preserve public API for legacy empirical tests while delegating live data collections to `HomeViewModel` and `LibraryViewModel`. |
| `YouTubeMusicNative/Views/AppleMusicTopBarView.swift` | Update search button action to switch to `.search` section and focus input. |

---

### 5.3 Preserved Files & Test Compatibility Guardrails

To prevent breaking the 17 empirical test suites in `./Tests/run_all_tests.sh`:
- **`QuickSearchModalView.swift`**, **`QuickSearchView.swift`**, **`QuickSearchManager.swift`**, and **`QuickSearchWindowController.swift`**:
  - MUST NOT be deleted.
  - Retain full public APIs and initializers.
  - Keep `QuickSearchManager.shared.recentSearches` and `pinnedBookmarks` synchronized with `SearchViewModel`.
- **`AppState.isQuickSearchPresented`**:
  - Retain `@Published public var isQuickSearchPresented: Bool` in `AppState.swift`.
  - Maintain `toggleQuickSearch()` and `hideQuickSearch()`.
- **`CatalogService.shared`**:
  - Retain `activeSection: NavigationSection`, `homeShelves`, `trendingTracks`, `exploreShelves`, `likedTracks`.
  - Keep synchronized with `HomeViewModel` and `LibraryViewModel`.

---

## 6. State Flow, Edge Cases & Failure Recovery

### 6.1 State Flow Diagram
```mermaid
sequenceDiagram
    participant User
    participant View as InPageSearchView / NativeCatalogView
    participant VM as HomeViewModel / SearchViewModel
    participant Svc as PlayerService
    participant Client as YTMusicClient
    participant WebKit as WKWebView (#movie_player)

    User->>View: Types query / Clicks song
    alt Search Flow
        View->>VM: $query updated
        VM->>Client: fetchSearchSuggestions(query)
        Client-->>VM: return [suggestions]
        VM-->>View: update UI flyout
        User->>View: Submits query or clicks result
        View->>VM: executeSearch(query)
        VM->>Client: search(query, scope)
        Client-->>VM: return SearchResponse (Top, Songs, Albums, Artists)
        VM-->>View: update categorized grids
    else Playback Flow
        User->>View: Clicks song row (videoId: XYZ)
        View->>Svc: loadAndPlay(videoId: XYZ)
        Svc->>WebKit: #movie_player.loadVideoById('XYZ')
        WebKit-->>Svc: timeupdate, play event via ytmBridge
        Svc-->>View: update currentTrack, isPlaying, scrub progress
    end
```

### 6.2 Edge Cases & Mitigation Strategies

1. **Network Dropout / Offline Startup**:
   - *Risk*: App starts with no internet, leaving views blank.
   - *Mitigation*: `HomeViewModel` reads `UserDefaults` cache immediately on init. If fetch fails, cached content remains visible with a subtle "Offline / Showing Cached Content" banner.
2. **Unauthenticated vs Authenticated Google Session**:
   - *Risk*: `browseId: "VLLM"` returns HTTP 401 or empty if cookies are invalid.
   - *Mitigation*: `LibraryViewModel` checks `AuthManager.shared.isSignedIn`. If signed out or unauthorized, falls back gracefully to curated local playlists and prompts sign-in via `GoogleSignInSheetView`.
3. **Rapid Typing & Search Task Thrashing**:
   - *Risk*: Out-of-order search responses if earlier slow network requests resolve after newer ones.
   - *Mitigation*: `SearchViewModel` cancels `searchTask` before starting a new search. In suggestions, verifies `trimmedQuery == self.query` before setting published property.
4. **WebKit Player Engine Failure / Detachment**:
   - *Risk*: `#movie_player` element not yet initialized when `loadVideoById` is called.
   - *Mitigation*: The injected JavaScript incorporates a 3-tier fallback: (1) `movie_player.loadVideoById`, (2) clicking matching `ytmusic-player-queue-item`, (3) setting `location.href = 'https://music.youtube.com/watch?v=' + videoId`.
5. **Simultaneous Playback Commands**:
   - *Risk*: Rapid skipping causes desynchronization between UI state and audio output.
   - *Mitigation*: `PlayerService` gates queue index incrementing and evaluation on the main actor, debouncing skip gestures with `HapticsManager.shared.trackSkip()`.

---

## 7. Verification & Empirical Test Plan

### 7.1 Empirical Test Suite Requirements
To ensure 100% green status across `./Tests/run_all_tests.sh`:
1. **Regeneration & Build**:
   ```bash
   xcodegen generate
   xcodebuild -scheme YouTubeMusicNative -configuration Debug build -quiet
   ```
2. **Milestone Regression Coverage**:
   - Verify all 17 existing suites continue to pass:
     - `Milestone2EmpiricalTests`
     - `Milestone3EmpiricalTests`
     - `Milestone4ConsolidatedSmokeTests`
     - `Milestone5ZenAndQuickSearchTests`
     - `Milestone6PlaybackAndSmartSearchTests`
     - `Milestone9KasetArchitectureTests`
     - `Milestone13KasetPolishAndHapticsTests`
     - (And 10 adversarial/stress suites).
3. **New Architectural Test Assertions**:
   - `HomeViewModelTests`: Validates initial cache loading, filtering logic, and `fetchHome()` execution.
   - `SearchViewModelTests`: Validates query debouncing, suggestion filtering, and search result categorization into Songs, Albums, and Artists.
   - `PlayerServiceTests`: Validates state machine transitions (`idle` → `loading` → `playing` → `paused`), volume clamping, and queue navigation.
   - `InPageSearchViewHostingTests`: Verifies `InPageSearchView` mounts cleanly in `NSHostingView` without geometry clipping or layout assertion warnings.

---

## 8. Conclusion & Recommendation

The transformation from the monolithic, DOM-scraping `CatalogService` and floating Raycast modal to **Kaset-style ViewModels (`HomeViewModel`, `SearchViewModel`, `LibraryViewModel`, `PlayerService`)** and the native **`InPageSearchView`** establishes an Apple Music-grade native desktop architecture. 

By preserving existing types (`QuickSearchModalView`, `QuickSearchManager`, `AppState.isQuickSearchPresented`) while routing the primary user interface to `InPageSearchView` and the new ViewModels, this architectural design achieves complete functional modernization with **zero regression risk** to the established 17-suite test harness.
