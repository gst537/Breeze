# Scope: Milestone 2 - Kaset-Style ViewModels & PlayerService (R2)

## Architecture
- `HomeViewModel.swift`:
  - Singleton `HomeViewModel.shared` + `ObservableObject`.
  - Published properties: `shelves: [CatalogShelf]`, `quickPicks: [CatalogCard]`, `trendingTracks: [CatalogTrack]`, `selectedFilter: String`, `isLoading: Bool`, `errorMessage: String?`.
  - Queries `YTMusicClient.shared.fetchHome()`.
  - Filter chips ("All", "Energize", "Relax", "Workout", "Commute", "Focus", "Party").
  - Instant launch cache using `UserDefaults` (payload encoding `shelves`, `quickPicks`, `trendingTracks`).
  - Auth change observation: re-fetches personalized feed when `AuthManager.shared.$isSignedIn` changes.
- `SearchViewModel.swift`:
  - Singleton `SearchViewModel.shared` + `ObservableObject`.
  - Published properties: `query: String`, `suggestions: [String]`, `searchResults: CategorizedSearchResults`, `selectedScope: SearchScope`, `isSearching: Bool`.
  - Real-time debounced autocomplete via `YTMusicClient.shared.fetchSearchSuggestions`.
  - Segmented search results (Top Result, Songs, Albums, Artists, Playlists).
- `LibraryViewModel.swift`:
  - Singleton `LibraryViewModel.shared` + `ObservableObject`.
  - Loads user playlists, liked songs (`VLLM`), and listening history.
  - Graceful fallback when unauthenticated.
- `PlayerService.swift`:
  - Unified playback state machine.
  - Interacts with headless WebKit `#movie_player.loadVideoById`, volume, seek, queue sync.
  - Bridges state into `AppState.shared` and `NowPlayingManager.shared`.

## Interface Contracts
- See `PROJECT.md § Interface Contracts (M1 ↔ M2, M2 ↔ M3)`.

## Code Layout Ownership
- `YouTubeMusicNative/ViewModels/HomeViewModel.swift`
- `YouTubeMusicNative/ViewModels/SearchViewModel.swift`
- `YouTubeMusicNative/ViewModels/LibraryViewModel.swift`
- `YouTubeMusicNative/Services/PlayerService.swift`
