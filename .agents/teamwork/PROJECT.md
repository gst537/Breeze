# Project: YouTubeMusicNative Architectural Transformation

## Architecture
Re-architect YouTubeMusicNative from a hybrid WebKit scraping/mock architecture into a high-performance native macOS music application:
1. **InnerTube Direct Swift Client**: Direct HTTPS queries to `https://music.youtube.com/youtubei/v1/` (`browse`, `search`, `music/get_search_suggestions`, `next`, `player`) with WebKit cookie synchronization via `WKHTTPCookieStoreObserver` and dynamic `SAPISIDHASH` cryptographic header generation (`CryptoKit.Insecure.SHA1`).
2. **Kaset-Style ViewModels**: Decoupled, lifecycle-aware `HomeViewModel`, `SearchViewModel`, and `LibraryViewModel` querying `YTMusicClient` with local `UserDefaults` caching. `PlayerService` acts as a unified playback state machine driving the headless WebKit playback engine (`#movie_player.loadVideoById`, volume, seeking, queue synchronization).
3. **In-Page Apple Music Search**: Remove center floating ⌘K modal overlay (`QuickSearchModalView`) from foreground presentation. Implement integrated native `InPageSearchView` in the main window canvas with live autocomplete suggestions and segmented result grids (Songs, Albums, Artists, Playlists).
4. **NotchKit-Grade Dynamic Island**: Implement `NotchShape` with cubic Bézier curves (concave upper shoulders $R_s \approx 8–10\text{pt}$ matching MacBook bezel radius, convex bottom corners $R_b \approx 14–24\text{pt}$), animatable morphing, liquid glass materials, ambient artwork glow, harmonic mini-EQ waveform, and $\ge 6.0\text{pt}$ camera clearance invariant in medium/expanded detached modes.
5. **Active Menu Bar Sound-Wave & Popover Card**: Implement `MenuBarStatusController` with animated mini sound-wave indicator when playing, and `MenuBarPopoverView` Apple Music-grade popover card displaying high-res album artwork, track title, artist, transport controls, and volume slider.
6. **E2E Empirical Verification & Installation**: Maintain 100% pass across all empirical test suites in `./Tests/run_all_tests.sh`, synchronize source lists in Suite 1, build release binary, and install cleanly to `/Applications/YT Music.app`.

---

## Feature Inventory
| # | Feature | Description | Milestone | Source |
|---|---------|-------------|-----------|--------|
| 1 | WebKit Cookie Observer & Sync | Observe `WKWebsiteDataStore.default().httpCookieStore` to capture `SAPISID`, `__Secure-3PAPISID`, `LOGIN_INFO`, `SSID`, `SID` | M1 | R1 / Survey 1 |
| 2 | Cryptographic SAPISIDHASH Header | Native SHA1 generation (`SHA1(timestamp + " " + sapisid + " " + origin)`) for `Authorization: SAPISIDHASH {timestamp}_{digest}` | M1 | R1 / Survey 1 |
| 3 | InnerTube Direct HTTP Client | URLSession client for `/youtubei/v1/` (`browse`, `search`, `next`, `player`, `get_search_suggestions`) with `WEB_REMIX` headers | M1 | R1 / Survey 1 |
| 4 | Codable InnerTube Models & Parsers | Typed Swift models decoding polymorphic renderers into `CatalogShelf`, `CatalogCard`, `CatalogTrack`, `PlaybackQueue` | M1 | R1 / Survey 1 |
| 5 | Synchronized & Plain Lyrics Engine | Fetch lyrics via InnerTube `browseId` or LRCLIB fallback, parsing timestamps and lines into `LyricLine` | M1 | R1 / Survey 1 |
| 6 | Kaset-Style HomeViewModel | Decoupled feed querying `YTMusicClient.fetchHome()`, filter chips, pull-to-refresh, local `UserDefaults` caching | M2 | R2 / Survey 2 |
| 7 | Kaset-Style SearchViewModel | Debounced query (250ms), real-time InnerTube autocomplete suggestions, segmented result distribution | M2 | R2 / Survey 2 |
| 8 | Kaset-Style LibraryViewModel | Observes auth status, loads user playlists, liked songs (`VLLM`), and listening history | M2 | R2 / Survey 2 |
| 9 | Unified PlayerService State Machine | Drives headless WebKit playback engine (`#movie_player.loadVideoById`, volume, seek, queue sync) | M2 | R2 / Survey 2 |
| 10 | In-Page Apple Music Search Canvas | Native `InPageSearchView` rendering in main window when `activeSection == .search` with discovery empty state | M3 | R3 / Survey 2 |
| 11 | Live Autocomplete Flyout & Segments | Search bar with live suggestions flyout, scope pills, and segmented grids (Top Result, Songs, Albums, Artists) | M3 | R3 / Survey 2 |
| 12 | Raycast ⌘K Modal Decoupling | Remove `QuickSearchModalView` overlay from `MainWindowView` while preserving types for test compatibility | M3 | R3 / Survey 2 |
| 13 | NotchShape Cubic Bézier Curvature | Mathematical bezier curve with concave upper shoulders ($R_s \approx 8–10\text{pt}$) and convex bottom corners ($R_b \approx 14–24\text{pt}$) | M4 | R4 / Survey 3 |
| 14 | Dynamic Island Detached Notch Clearance | Maintain $\ge 6.0\text{pt}$ clearance below physical camera notch in medium and expanded modes | M4 | R4 / Survey 3 |
| 15 | Liquid Glass & Waveform Polish | Multi-layer backdrop (`.ultraThinMaterial` + obsidian gradient + specular rim), artwork glow, harmonic 4-bar mini-EQ | M4 | R4 / Survey 3 |
| 16 | DynamicIslandWindowController Updates | Window level `.mainMenu + 1`, multi-monitor screen tracking prioritizing built-in notch display | M4 | R4 / Survey 3 |
| 17 | Active Menu Bar Sound-Wave Status Item | `MenuBarStatusController` driving animated soundwave indicator when playing in macOS status bar | M5 | R5 / Survey 3 |
| 18 | MenuBarPopoverView Player Card | Apple Music-grade popover card with high-res artwork, track metadata, transport controls, scrubber, volume | M5 | R5 / Survey 3 |
| 19 | Popover & Status Backward Compatibility | Preserve `PopoverPlayerView` and `StatusItemView` public interfaces for existing test suites | M5 | R5 / Survey 3 |
| 20 | Test Suite Source Synchronization | Synchronize newly added Swift files in `Tests/run_all_tests.sh` (lines 27–67) and `project.yml` | M6 | R6 / Survey 3 |
| 21 | Full Empirical Regression Verification | Run all 17 test suites via `./Tests/run_all_tests.sh` ensuring 100% pass | M6 | R6 / Survey 3 |
| 22 | Release Build & /Applications Install | Execute `Scripts/install_app.sh`, build release binary, and install cleanly to `/Applications/YT Music.app` | M6 | R6 / Survey 3 |

---

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| 1 | InnerTube API & Auth Bridge | `CookieSyncManager.swift`, `YTMusicClient.swift`, `InnerTubeModels.swift`, `SAPISIDHASH` crypto, lyrics parser | none | DONE (Verified: 18/18 suites green, CLEAN audit) |
| 2 | Kaset ViewModels & PlayerService | `HomeViewModel.swift`, `SearchViewModel.swift`, `LibraryViewModel.swift`, `PlayerService.swift`, headless WebKit playback | M1 | DONE (Verified: 18/18 suites green, CLEAN audit) |
| 3 | Native In-Page Apple Music Search | `InPageSearchView.swift`, live autocomplete flyout, segmented result grids, toolbar/sidebar integration, ⌘K decoupling | M2 | DONE (Verified: 18/18 suites green, CLEAN audit) |
| 4 | NotchKit-Grade Dynamic Island | `NotchShape.swift` bezier curves, hardware notch clearance, liquid glass styling, artwork glow, mini-EQ waveform | none | DONE (Verified: 18/18 suites green, CLEAN audit) |
| 5 | Active Menu Bar Status & Popover | `MenuBarStatusController.swift`, `MenuBarPopoverView.swift`, animated sound-wave indicator, backward-compat shims | none | PLANNED |
| 6 | Verification, Build & App Install | Synchronize `Tests/run_all_tests.sh`, run all test suites (100% green), install to `/Applications/YT Music.app` | M1, M2, M3, M4, M5 | PLANNED |

---

## Interface Contracts

### M1 ↔ M2 (YTMusicClient ↔ ViewModels)
```swift
public final class YTMusicClient {
    public static let shared: YTMusicClient
    public func fetchHome() async throws -> (shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard])
    public func search(query: String, filter: SearchFilter?) async throws -> SearchResultsPayload
    public func fetchSearchSuggestions(query: String) async throws -> [String]
    public func fetchNextQueue(videoId: String, playlistId: String?) async throws -> PlaybackQueuePayload
    public func fetchLyrics(videoId: String) async throws -> [LyricLine]
}

public final class CookieSyncManager: NSObject, ObservableObject {
    public static let shared: CookieSyncManager
    public var isAuthenticated: Bool { get }
    public func authorizationHeader(timestamp: Int) -> String?
    public func cookieHeaderString() -> String
}
```

### M2 ↔ M3 (ViewModels & PlayerService ↔ UI & Search Views)
```swift
public final class SearchViewModel: ObservableObject {
    public static let shared: SearchViewModel
    @Published public var query: String
    @Published public private(set) var suggestions: [String]
    @Published public private(set) var searchResults: CategorizedSearchResults
    @Published public var selectedScope: SearchScope
    @Published public private(set) var isSearching: Bool
    public func commitSearch(query: String)
}

public final class PlayerService: ObservableObject {
    public static let shared: PlayerService
    public func playTrack(videoId: String, title: String, artist: String, album: String, artworkUrl: String?)
    public func togglePlayPause()
    public func seek(to seconds: Double)
    public func setVolume(_ volume: Double)
}
```

### M4 ↔ M5 (Dynamic Island & Menu Bar ↔ App State & NowPlaying)
```swift
public struct NotchShape: Shape, Animatable {
    public var shoulderRadius: CGFloat
    public var bottomCornerRadius: CGFloat
    public var isAttached: Bool
}

public final class MenuBarStatusController: NSObject, ObservableObject {
    public static let shared: MenuBarStatusController
    public func setup()
    public func updatePlaybackState(isPlaying: Bool, track: CurrentTrack)
}
```

---

## Code Layout
- `YouTubeMusicNative/Services/`
  - `YTMusicClient.swift` (New InnerTube client)
  - `CookieSyncManager.swift` (WebKit cookie sync & SAPISIDHASH)
  - `InnerTubeModels.swift` (Codable payloads & parsers)
  - `PlayerService.swift` (Unified playback state machine)
- `YouTubeMusicNative/ViewModels/`
  - `HomeViewModel.swift` (Kaset-style home feed)
  - `SearchViewModel.swift` (Kaset-style search & suggestions)
  - `LibraryViewModel.swift` (Kaset-style user library)
- `YouTubeMusicNative/Views/Search/`
  - `InPageSearchView.swift` (Native Apple Music in-page search)
- `YouTubeMusicNative/DynamicIsland/`
  - `NotchShape.swift` (Bézier curves & morphing math)
  - `DynamicIslandView.swift` (Liquid glass & mini-EQ)
  - `DynamicIslandWindowController.swift` (Window level & notch positioning)
- `YouTubeMusicNative/Views/MenuBar/`
  - `MenuBarStatusController.swift` (Animated sound-wave status item)
  - `MenuBarPopoverView.swift` (Apple Music-grade popover card)
  - `PopoverPlayerView.swift` (Backward-compatibility wrapper)
  - `StatusItemView.swift` (Backward-compatibility wrapper)
- `Tests/`
  - `run_all_tests.sh` (Empirical test suite runner with synchronized source list)
- `Scripts/`
  - `install_app.sh` (Release build & `/Applications/YT Music.app` installer)
