# Survey Report: R1. Direct Swift InnerTube API Client & Auth Bridge

**Subagent**: Explorer (`explorer_survey_1`)  
**Mission**: Architectural Survey & Technical Specification for R1  
**Project**: YouTubeMusicNative (macOS 13.0+, Swift 5.9, Xcode 16.0)  
**Date**: 2026-11-05  

---

## Executive Summary

The current `YouTubeMusicNative` codebase relies on a hybrid mechanism where the catalog is primarily populated by static, hardcoded mock structures in `CatalogService.swift`, supplemented by fragile JavaScript DOM and `fetch()` injections evaluated inside `WKWebView` via `WebViewManager.swift`.

Implementing **R1: Direct Swift InnerTube API Client & Auth Bridge** transforms the application into a first-class, native macOS music client (matching the architecture of Kaset):
1. **Direct Swift Networking**: Standalone `YTMusicClient` communicating over HTTPS directly with `https://music.youtube.com/youtubei/v1/` endpoints (`browse`, `search`, `next`, `player`, `music/get_search_suggestions`) using `URLSession`.
2. **WebKit Auth Bridge & Cookie Synchronization**: An active `CookieSyncManager` implementing `WKHTTPCookieStoreObserver` on `WKWebsiteDataStore.default().httpCookieStore` that automatically tracks Google login cookies (`SAPISID`, `__Secure-3PAPISID`, `LOGIN_INFO`, `SSID`, `SID`).
3. **Cryptographic `SAPISIDHASH` Generator**: Native SHA-1 calculation (`Insecure.SHA1` via `CryptoKit`) generating `Authorization: SAPISIDHASH {timestamp}_{digest}` headers matching Google's client security specification.
4. **Resilient Codable Schemas & Parsers**: Typed Swift models for InnerTube's polymorphic renderer trees that decode home shelves, quick picks, categorized search results, watch next queues, and synchronized/plain lyrics.
5. **Backwards Compatibility**: Seamlessly populates existing SwiftUI models (`CatalogShelf`, `CatalogCard`, `CatalogTrack`, `LyricLine`) ensuring zero regression across the 17 existing empirical test suites.

---

## 1. WebKit Authentication & Cookie Synchronization

### 1.1 Current Architecture & Limitations
- **Current Auth Flow (`AuthManager.swift`)**:
  - Checks `WKWebsiteDataStore.default().httpCookieStore.getAllCookies` on startup and on manual trigger (`checkAuthStatus`).
  - Merely checks if `SAPISID`, `LOGIN_INFO`, or `SSID` exists to toggle `@Published public var isSignedIn: Bool`.
  - Does NOT export cookies or synchronize them with `URLSession` or `HTTPCookieStorage`.
- **Current Web Client (`WebViewManager.swift`)**:
  - Hosts `WKWebView` on `https://music.youtube.com`.
  - Intercepts popups in `webView(_:createWebViewWith:for:windowFeatures:)` to allow Google authentication windows (`accounts.google.com`), and reloads the main web view on `webViewDidClose`.
  - Attempts to scrape data by injecting JavaScript (`fetch('/youtubei/v1/browse')`) and posting JSON back through `WKScriptMessageHandler` (`ytmCatalog`, `ytmQueue`).

### 1.2 Proposed Architecture: `CookieSyncManager`
`CookieSyncManager` will be a singleton service (`ObservableObject`) conforming to `WKHTTPCookieStoreObserver`.

```swift
import Foundation
import WebKit
import Combine
import CryptoKit

public final class CookieSyncManager: NSObject, ObservableObject, WKHTTPCookieStoreObserver {
    public static let shared = CookieSyncManager()

    @Published public private(set) var isAuthenticated: Bool = false
    @Published public private(set) var userDisplayName: String = ""
    @Published public private(set) var cookies: [HTTPCookie] = []
    
    private let cookieStore = WKWebsiteDataStore.default().httpCookieStore
    private let origin = "https://music.youtube.com"

    private override init() {
        super.init()
        cookieStore.add(self)
        refreshCookies()
    }

    public func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {
        refreshCookies()
    }

    public func refreshCookies(completion: (() -> Void)? = nil) {
        cookieStore.getAllCookies { [weak self] allCookies in
            guard let self = self else { return }
            let relevant = allCookies.filter { cookie in
                cookie.domain.contains("youtube.com") || cookie.domain.contains("google.com")
            }
            let sapisid = relevant.first { $0.name == "SAPISID" || $0.name == "__Secure-3PAPISID" }
            let signedIn = (sapisid != nil && !sapisid!.value.isEmpty)

            DispatchQueue.main.async {
                self.cookies = relevant
                self.isAuthenticated = signedIn
                completion?()
            }
        }
    }

    public func cookieHeaderString() -> String {
        return cookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
    }

    public func authorizationHeader(timestamp: Int = Int(Date().timeIntervalSince1970)) -> String? {
        guard let sapisidCookie = cookies.first(where: { $0.name == "SAPISID" || $0.name == "__Secure-3PAPISID" }),
              !sapisidCookie.value.isEmpty else {
            return nil
        }
        let sapisid = sapisidCookie.value
        let message = "\(timestamp) \(sapisid) \(origin)"
        let digest = Insecure.SHA1.hash(data: Data(message.utf8))
        let hexString = digest.map { String(format: "%02x", $0) }.joined()
        return "SAPISIDHASH \(timestamp)_\(hexString)"
    }
}
```

### 1.3 Key Technical Advantages
1. **Event-Driven Liveness**: By adopting `WKHTTPCookieStoreObserver`, any login completion, session refresh, or cookie revocation in the headless web view immediately propagates to the native Swift network layer.
2. **Cookie Header Injection**: Rather than relying on Foundation's global `HTTPCookieStorage.shared` (which suffers from domain isolation and sandboxing discrepancies), `CookieSyncManager` builds explicit `Cookie` header strings injected directly into outgoing `URLRequest` instances.
3. **Zero Third-Party Dependencies**: Uses Apple's native `CryptoKit.Insecure.SHA1` (macOS 10.15+) for cryptographic hashing.

---

## 2. InnerTube Protocol, Endpoints & Header Requirements

### 2.1 Cryptographic SAPISIDHASH Specification
Google InnerTube requires authenticated web requests to provide an `Authorization` header calculated over the session's `SAPISID` (or `__Secure-3PAPISID`) cookie:
- **Formula**:
  $$\text{Hash} = \text{SHA1}(\text{timestamp} + \text{" "} + \text{SAPISID} + \text{" "} + \text{Origin})$$
  $$\text{Header} = \text{"SAPISIDHASH "} + \text{timestamp} + \text{"_"} + \text{lowercase\_hex}(\text{Hash})$$
- **Parameters**:
  - `timestamp`: Unix epoch seconds (`Int(Date().timeIntervalSince1970)`).
  - `sapisid`: String value of the active `SAPISID` (fallback to `__Secure-3PAPISID`).
  - `Origin`: Fixed constant `"https://music.youtube.com"`.
  - **Digest format**: 40 lowercase hexadecimal characters (`%02x`).

### 2.2 Complete HTTP Header Requirements
Every request from `YTMusicClient` to `https://music.youtube.com/youtubei/v1/` must supply the following headers:

| Header Name | Value / Format | Purpose |
|---|---|---|
| `Content-Type` | `application/json` | InnerTube payload format |
| `User-Agent` | `Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15` | Emulates Safari macOS desktop client |
| `Origin` | `https://music.youtube.com` | CORS origin verification |
| `Referer` | `https://music.youtube.com/` | Web client referrer |
| `X-Origin` | `https://music.youtube.com` | Google internal origin check |
| `X-YouTube-Client-Name` | `67` | Integer ID corresponding to `WEB_REMIX` |
| `X-YouTube-Client-Version` | `1.20240101.01.00` | Supported client schema version |
| `X-Goog-AuthUser` | `0` | Primary Google user account index |
| `Cookie` | `SID=...; HSID=...; SSID=...; APISID=...; SAPISID=...; LOGIN_INFO=...` | Full session cookies from `CookieSyncManager` |
| `Authorization` | `SAPISIDHASH {timestamp}_{digest}` | Dynamic cryptographic auth token (omitted in guest mode) |

### 2.3 InnerTube Context JSON Payload
InnerTube requests require a standard context dictionary in the JSON body:
```json
{
  "context": {
    "client": {
      "clientName": "WEB_REMIX",
      "clientVersion": "1.20240101.01.00",
      "hl": "en",
      "gl": "US"
    }
  }
}
```

### 2.4 Surveyed InnerTube Endpoints

| Endpoint | Method | Path | Request Parameters | Primary Usage |
|---|---|---|---|---|
| **Browse** | `POST` | `/youtubei/v1/browse` | `browseId` (`FEmusic_home`, `VLLM`, `FEmusic_explore`, `FEmusic_charts`, `MPLY...`), optional `continuation` | Home feed shelves, Liked songs playlist, Explore categories, Lyrics content |
| **Search** | `POST` | `/youtubei/v1/search` | `query` (String), optional `params` (filter for Songs, Albums, Artists) | In-page search segmented results |
| **Search Suggestions** | `POST` | `/youtubei/v1/music/get_search_suggestions` | `input` (String) | Instant autocomplete suggestions dropdown |
| **Watch Next** | `POST` | `/youtubei/v1/next` | `videoId` (String), optional `playlistId` | Playback queue, Next suggestions, Lyrics `browseId` discovery |
| **Player** | `POST` | `/youtubei/v1/player` | `videoId` (String) | Track metadata, playability status, duration verification |

---

## 3. Codable Models and Parsing Pipeline

### 3.1 InnerTube Schema Design Principles
InnerTube responses are deep, polymorphic JSON structures with nested renderers. To ensure high reliability:
1. **All renderer fields are optional (`?`)**: Changes in YouTube's backend never throw fatal decoding errors.
2. **Flattening / Helper Accessors**: Common constructs (like `runs` text arrays and thumbnail lists) provide computed accessors (`var text: String`, `var bestThumbnailUrl: String`).
3. **Decoupled Internal Models**: InnerTube raw Codable models are parsed into the application's clean presentation models (`CatalogShelf`, `CatalogCard`, `CatalogTrack`, `LyricLine`).

### 3.2 Detailed Model Schemas (`InnerTubeModels.swift`)

```swift
import Foundation

// MARK: - Core Common Primitives
public struct InnerTubeContextPayload: Codable {
    public let client: InnerTubeClientInfo
    
    public init(clientName: String = "WEB_REMIX", clientVersion: String = "1.20240101.01.00", hl: String = "en", gl: String = "US") {
        self.client = InnerTubeClientInfo(clientName: clientName, clientVersion: clientVersion, hl: hl, gl: gl)
    }
}

public struct InnerTubeClientInfo: Codable {
    public let clientName: String
    public let clientVersion: String
    public let hl: String
    public let gl: String
}

public struct InnerTubeRuns: Codable {
    public let runs: [InnerTubeRun]?
    public var text: String {
        runs?.compactMap { $0.text }.joined() ?? ""
    }
}

public struct InnerTubeRun: Codable {
    public let text: String?
    public let bold: Bool?
    public let navigationEndpoint: InnerTubeNavigationEndpoint?
}

public struct InnerTubeThumbnails: Codable {
    public let thumbnails: [InnerTubeThumbnail]?
    public var bestUrl: String {
        thumbnails?.last?.url ?? ""
    }
}

public struct InnerTubeThumbnail: Codable {
    public let url: String
    public let width: Int?
    public let height: Int?
}

public struct InnerTubeNavigationEndpoint: Codable {
    public let watchEndpoint: InnerTubeWatchEndpoint?
    public let browseEndpoint: InnerTubeBrowseEndpoint?
}

public struct InnerTubeWatchEndpoint: Codable {
    public let videoId: String?
    public let playlistId: String?
}

public struct InnerTubeBrowseEndpoint: Codable {
    public let browseId: String?
}

// MARK: - Browse Models
public struct InnerTubeBrowseRequest: Codable {
    public let context: InnerTubeContextPayload
    public let browseId: String?
    public let continuation: String?
}

public struct InnerTubeBrowseResponse: Codable {
    public let contents: InnerTubeBrowseContents?
}

public struct InnerTubeBrowseContents: Codable {
    public let singleColumnBrowseResultsRenderer: InnerTubeSingleColumnBrowseResultsRenderer?
    public let sectionListRenderer: InnerTubeSectionListRenderer?
}

public struct InnerTubeSingleColumnBrowseResultsRenderer: Codable {
    public let tabs: [InnerTubeTab]?
}

public struct InnerTubeTab: Codable {
    public let tabRenderer: InnerTubeTabRenderer?
}

public struct InnerTubeTabRenderer: Codable {
    public let title: String?
    public let endpoint: InnerTubeNavigationEndpoint?
    public let content: InnerTubeTabContent?
}

public struct InnerTubeTabContent: Codable {
    public let sectionListRenderer: InnerTubeSectionListRenderer?
    public let musicQueueRenderer: InnerTubeMusicQueueRenderer?
}

public struct InnerTubeSectionListRenderer: Codable {
    public let contents: [InnerTubeSectionContent]?
}

public struct InnerTubeSectionContent: Codable {
    public let musicCarouselShelfRenderer: InnerTubeMusicCarouselShelfRenderer?
    public let musicShelfRenderer: InnerTubeMusicShelfRenderer?
    public let musicPlaylistShelfRenderer: InnerTubeMusicPlaylistShelfRenderer?
    public let musicDescriptionShelfRenderer: InnerTubeMusicDescriptionShelfRenderer?
    public let musicCardShelfRenderer: InnerTubeMusicCardShelfRenderer?
}

// MARK: - Carousel & Shelf Renderers
public struct InnerTubeMusicCarouselShelfRenderer: Codable {
    public let header: InnerTubeCarouselHeader?
    public let contents: [InnerTubeShelfItem]?
}

public struct InnerTubeCarouselHeader: Codable {
    public let musicCarouselShelfBasicHeaderRenderer: InnerTubeMusicCarouselShelfBasicHeaderRenderer?
}

public struct InnerTubeMusicCarouselShelfBasicHeaderRenderer: Codable {
    public let title: InnerTubeRuns?
    public let strapline: InnerTubeRuns?
}

public struct InnerTubeMusicShelfRenderer: Codable {
    public let title: InnerTubeRuns?
    public let contents: [InnerTubeShelfItem]?
}

public struct InnerTubeMusicPlaylistShelfRenderer: Codable {
    public let contents: [InnerTubeShelfItem]?
}

public struct InnerTubeShelfItem: Codable {
    public let musicTwoRowItemRenderer: InnerTubeMusicTwoRowItemRenderer?
    public let musicResponsiveListItemRenderer: InnerTubeMusicResponsiveListItemRenderer?
}

public struct InnerTubeMusicTwoRowItemRenderer: Codable {
    public let title: InnerTubeRuns?
    public let subtitle: InnerTubeRuns?
    public let thumbnailRenderer: InnerTubeMusicThumbnailRendererWrapper?
    public let navigationEndpoint: InnerTubeNavigationEndpoint?
}

public struct InnerTubeMusicThumbnailRendererWrapper: Codable {
    public let musicThumbnailRenderer: InnerTubeMusicThumbnailRenderer?
}

public struct InnerTubeMusicThumbnailRenderer: Codable {
    public let thumbnail: InnerTubeThumbnails?
}

public struct InnerTubeMusicResponsiveListItemRenderer: Codable {
    public let flexColumns: [InnerTubeFlexColumn]?
    public let thumbnail: InnerTubeMusicThumbnailRendererWrapper?
    public let playlistItemData: InnerTubePlaylistItemData?
    public let onTap: InnerTubeNavigationEndpoint?
}

public struct InnerTubeFlexColumn: Codable {
    public let musicResponsiveListItemFlexColumnRenderer: InnerTubeFlexColumnRenderer?
}

public struct InnerTubeFlexColumnRenderer: Codable {
    public let title: InnerTubeRuns?
}

public struct InnerTubePlaylistItemData: Codable {
    public let videoId: String?
}

// MARK: - Search Models
public struct InnerTubeSearchRequest: Codable {
    public let context: InnerTubeContextPayload
    public let query: String
    public let params: String?
}

public struct InnerTubeSearchResponse: Codable {
    public let contents: InnerTubeSearchContents?
}

public struct InnerTubeSearchContents: Codable {
    public let tabbedSearchResultsRenderer: InnerTubeTabbedSearchResultsRenderer?
}

public struct InnerTubeTabbedSearchResultsRenderer: Codable {
    public let tabs: [InnerTubeTab]?
}

public struct InnerTubeMusicCardShelfRenderer: Codable {
    public let title: InnerTubeRuns?
    public let subtitle: InnerTubeRuns?
    public let thumbnail: InnerTubeMusicThumbnailRendererWrapper?
    public let onTap: InnerTubeNavigationEndpoint?
}

// MARK: - Autocomplete Suggestions
public struct InnerTubeSuggestionsRequest: Codable {
    public let context: InnerTubeContextPayload
    public let input: String
}

public struct InnerTubeSuggestionsResponse: Codable {
    public let contents: [InnerTubeSuggestionSection]?
}

public struct InnerTubeSuggestionSection: Codable {
    public let searchSuggestionsSectionRenderer: InnerTubeSearchSuggestionsSectionRenderer?
}

public struct InnerTubeSearchSuggestionsSectionRenderer: Codable {
    public let contents: [InnerTubeSuggestionItem]?
}

public struct InnerTubeSuggestionItem: Codable {
    public let searchSuggestionRenderer: InnerTubeSearchSuggestionRenderer?
}

public struct InnerTubeSearchSuggestionRenderer: Codable {
    public let suggestion: InnerTubeRuns?
}

// MARK: - Watch Next & Queue Models
public struct InnerTubeNextRequest: Codable {
    public let context: InnerTubeContextPayload
    public let videoId: String?
    public let playlistId: String?
}

public struct InnerTubeNextResponse: Codable {
    public let contents: InnerTubeNextContents?
}

public struct InnerTubeNextContents: Codable {
    public let singleColumnMusicWatchNextResultsRenderer: InnerTubeSingleColumnMusicWatchNextResultsRenderer?
}

public struct InnerTubeSingleColumnMusicWatchNextResultsRenderer: Codable {
    public let tabbedRenderer: InnerTubeWatchNextTabbedRenderer?
}

public struct InnerTubeWatchNextTabbedRenderer: Codable {
    public let watchNextTabbedResultsRenderer: InnerTubeWatchNextTabbedResultsRenderer?
}

public struct InnerTubeWatchNextTabbedResultsRenderer: Codable {
    public let tabs: [InnerTubeWatchNextTab]?
}

public struct InnerTubeWatchNextTab: Codable {
    public let tabRenderer: InnerTubeTabRenderer?
}

public struct InnerTubeMusicQueueRenderer: Codable {
    public let content: InnerTubeQueueContent?
}

public struct InnerTubeQueueContent: Codable {
    public let playlistPanelRenderer: InnerTubePlaylistPanelRenderer?
}

public struct InnerTubePlaylistPanelRenderer: Codable {
    public let contents: [InnerTubePlaylistPanelItem]?
}

public struct InnerTubePlaylistPanelItem: Codable {
    public let playlistPanelVideoRenderer: InnerTubePlaylistPanelVideoRenderer?
}

public struct InnerTubePlaylistPanelVideoRenderer: Codable {
    public let title: InnerTubeRuns?
    public let longBylineText: InnerTubeRuns?
    public let lengthText: InnerTubeRuns?
    public let thumbnail: InnerTubeThumbnails?
    public let videoId: String?
    public let selected: Bool?
}

// MARK: - Lyrics Models
public struct InnerTubeMusicDescriptionShelfRenderer: Codable {
    public let description: InnerTubeRuns?
    public let footer: InnerTubeRuns?
}
```

### 3.3 Parsers Architecture (`InnerTubeParsers.swift`)

1. **`HomeParser`**:
   - Traverses `browse` response section list.
   - For `musicCarouselShelfRenderer`: Extracts title (`"Listen again"`, `"Quick picks"`, etc.) and subtitle/strapline. Maps `musicTwoRowItemRenderer` elements into `CatalogCard`.
   - For `musicShelfRenderer`: Extracts list items and maps them into `CatalogTrack` or `CatalogCard`.
   - Extracts trending tracks from the primary songs shelf to populate `trendingTracks`.
2. **`SearchParser`**:
   - Parses `tabbedSearchResultsRenderer`.
   - Categorizes shelves into:
     - `topResult`: from `musicCardShelfRenderer`.
     - `songs`: from shelf with title `"Songs"`.
     - `albums`: from shelf with title `"Albums"`.
     - `artists`: from shelf with title `"Artists"`.
     - `playlists`: from shelf with title `"Community playlists"` or `"Playlists"`.
3. **`NextQueueParser`**:
   - Inspects `watchNextTabbedResultsRenderer.tabs[0]` for `musicQueueRenderer.content.playlistPanelRenderer`.
   - Maps each `playlistPanelVideoRenderer` to `CatalogTrack(title:artist:duration:artworkUrl:videoId:)`.
   - Inspects `tabs` for title `"Lyrics"` and extracts `endpoint.browseEndpoint.browseId` (`MPLY...`).
4. **`LyricsParser` & Hybrid Strategy**:
   - First step: If InnerTube lyrics `browseId` is provided by `NextQueueParser`, query `/youtubei/v1/browse` to extract `musicDescriptionShelfRenderer.description.text` and `footer.text`.
   - Second step: Concurrently or as primary for time synchronization, query `https://lrclib.net/api/get` using track title and artist.
   - If synchronized lyrics (LRC) exist, parse via `LyricsManager.parseLRC` into `[LyricLine]`.
   - If LRCLIB fails or only has plain text, fallback cleanly to InnerTube's official lyrics!

---

## 4. Affected Codebase Files & Interface Contracts

### 4.1 File Matrix

| File Path | Action | Description & Scope |
|---|---|---|
| `YouTubeMusicNative/Services/InnerTube/YTMusicClient.swift` | **Create** | Core HTTP client handling `/browse`, `/search`, `/next`, `/player`, and autocomplete requests. |
| `YouTubeMusicNative/Services/InnerTube/CookieSyncManager.swift` | **Create** | WebKit cookie observer, live cookie extraction, and dynamic `SAPISIDHASH` computation. |
| `YouTubeMusicNative/Services/InnerTube/InnerTubeContext.swift` | **Create** | Client context constants (`WEB_REMIX`, version `1.20240101.01.00`, locale). |
| `YouTubeMusicNative/Services/InnerTube/Models/InnerTubeModels.swift` | **Create** | Codable request/response models for all 5 InnerTube endpoints. |
| `YouTubeMusicNative/Services/InnerTube/Parsers/InnerTubeParsers.swift` | **Create** | Parser implementations converting InnerTube JSON into `CatalogShelf`, `CatalogCard`, `CatalogTrack`. |
| `YouTubeMusicNative/Auth/AuthManager.swift` | **Refactor** | Hook `CookieSyncManager` to monitor authentication status and trigger signed-in states. |
| `YouTubeMusicNative/Services/CatalogService.swift` | **Refactor** | Replace mock fallbacks and JavaScript scraping with calls to `YTMusicClient.shared`. |
| `YouTubeMusicNative/App/WebViewManager.swift` | **Refactor** | Strip obsolete DOM scraping (`harvestCatalog`, `harvestQueue`); preserve `#movie_player` playback engine. |
| `YouTubeMusicNative/Lyrics/LyricsManager.swift` | **Refactor** | Add InnerTube lyrics fetch capability alongside existing LRCLIB parser. |
| `Tests/EmpiricalTests/InnerTubeClientTests.swift` | **Create** | Comprehensive empirical tests verifying `SAPISIDHASH`, client request building, and parsing. |
| `Tests/run_all_tests.sh` | **Update** | Include new InnerTube files in test compilation and runner scripts. |

### 4.2 ViewModel Interface Contracts (Paving Way for R2)

```swift
// Public interface contract of YTMusicClient for ViewModels
public protocol YTMusicClientProtocol {
    func fetchHome() async throws -> (shelves: [CatalogShelf], trending: [CatalogTrack])
    func fetchLikedTracks() async throws -> [CatalogTrack]
    func search(query: String, filter: SearchFilter?) async throws -> SearchResults
    func getSearchSuggestions(query: String) async throws -> [String]
    func fetchNext(videoId: String, playlistId: String?) async throws -> NextResult
    func fetchLyrics(browseId: String) async throws -> (lyrics: String, footer: String)
    func fetchPlayer(videoId: String) async throws -> PlayerDetails
}

public struct SearchResults {
    public let topResult: CatalogCard?
    public let songs: [CatalogTrack]
    public let albums: [CatalogCard]
    public let artists: [CatalogCard]
    public let playlists: [CatalogCard]
}

public struct NextResult {
    public let queue: [CatalogTrack]
    public let lyricsBrowseId: String?
    public let currentVideoId: String
}
```

---

## 5. Edge Cases, Risks & Mitigations

### 5.1 Guest Mode vs Authenticated Mode
- **Edge Case**: First-time launch or logged-out users do not possess a `SAPISID` cookie.
- **Risk**: Generating an invalid or empty `SAPISIDHASH` header could cause YouTube to reject requests with HTTP 400/401.
- **Mitigation**: When `CookieSyncManager.shared.isAuthenticated == false` or `SAPISID` is missing, `YTMusicClient` must omit the `Authorization` header entirely. YouTube Music's InnerTube API natively serves guest catalog data (`FEmusic_home`, search, `next`) to unauthenticated `WEB_REMIX` clients.

### 5.2 InnerTube Schema Polymorphism & Schema Drift
- **Edge Case**: YouTube frequently experiments with new renderer types (`musicTastebuilderShelfRenderer`, `musicVisualHeaderRenderer`) or reorganizes run structures.
- **Risk**: Standard `Decodable` parsing fails if any required field is missing.
- **Mitigation**: Every field in `InnerTubeModels.swift` is marked optional with default `nil`. Parser implementations iterate safely over polymorphic containers using `compactMap` and log unknown renderers without terminating.

### 5.3 Offline Mode & Network Latency
- **Edge Case**: Application starts without internet connectivity or experiences transient packet loss.
- **Risk**: UI would display empty screens or broken shelves.
- **Mitigation**: `CatalogService` retains its base cached catalog structures as a fallback tier. When network queries fail, `CatalogService` serves the cached catalog while presenting a non-intrusive offline indicator.

### 5.4 Test Harness Standalone Compilation (`run_all_tests.sh`)
- **Edge Case**: In `./Tests/run_all_tests.sh`, Milestone 2 tests (`Milestone2EmpiricalTests.swift`) are compiled directly via standalone `swiftc` by passing an explicit list of source files, rather than linking dynamically against `YouTubeMusicNative.debug.dylib`.
- **Risk**: Adding dependencies on new types without updating `run_all_tests.sh` causes compiler failures during test runs.
- **Mitigation**: Any new file added under `YouTubeMusicNative/Services/InnerTube/` must either be added to the file list in `run_all_tests.sh` or encapsulated cleanly to preserve standalone test execution.

---

## 6. Verification Plan & Test Strategy

To verify R1 implementation independently:
1. **Cryptographic `SAPISIDHASH` Unit Tests**:
   - Provide a known test vector (`timestamp = 1700000000`, `sapisid = "test_sapisid_value"`, `origin = "https://music.youtube.com"`).
   - Assert that the calculated SHA-1 digest exactly matches the pre-computed hash `b5...`.
2. **InnerTube Header Generation Test**:
   - Build a `URLRequest` via `YTMusicClient.buildRequest(endpoint:body:)`.
   - Assert all required headers (`X-YouTube-Client-Name: 67`, `X-YouTube-Client-Version`, `Origin`, `User-Agent`, `Content-Type`) are present.
3. **Mock InnerTube JSON Response Parsing Tests**:
   - Feed fixture JSON representations of `browse` (home feed with `musicCarouselShelfRenderer` and `musicTwoRowItemRenderer`), `search` (with songs and albums), `next` (queue with `playlistPanelVideoRenderer`), and `lyrics` (`musicDescriptionShelfRenderer`).
   - Assert that `HomeParser`, `SearchParser`, `NextQueueParser`, and `LyricsParser` successfully extract models into `[CatalogShelf]`, `[CatalogTrack]`, and `[LyricLine]`.
4. **End-to-End Test Suite Execution**:
   - Execute `./Tests/run_all_tests.sh` and ensure 100% green pass rate (all 17 suites pass cleanly).
