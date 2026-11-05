# Scope: Milestone 1 - InnerTube API Client & WebKit Auth Bridge (R1)

## Architecture
- `CookieSyncManager.swift`: `WKHTTPCookieStoreObserver` listening on `WKWebsiteDataStore.default().httpCookieStore` to capture session cookies (`SAPISID`, `__Secure-3PAPISID`, `LOGIN_INFO`, `SSID`, `SID`). Generates `Authorization: SAPISIDHASH {timestamp}_{digest}` using native `CryptoKit.Insecure.SHA1(timestamp + " " + sapisid + " " + origin)`.
- `YTMusicClient.swift`: Standalone Swift URLSession client targeting `https://music.youtube.com/youtubei/v1/` endpoints (`browse`, `search`, `music/get_search_suggestions`, `next`, `player`). Supplies full client headers (`X-YouTube-Client-Name: 67`, `X-YouTube-Client-Version: 1.20240101.01.00`, `Origin`, `User-Agent`, `Cookie`, `Authorization`).
- `InnerTubeModels.swift`: Decodable/Encodable polymorphic schemas decoding nested InnerTube responses into typed models (`CatalogShelf`, `CatalogCard`, `CatalogTrack`, `PlaybackQueue`, `LyricLine`).
- `Lyrics Engine`: Synchronized lyrics parser supporting LRC format and fallback.

## Milestones / Iteration Breakdown
- Sub-Task 1: `CookieSyncManager.swift` with `WKHTTPCookieStoreObserver` and `CryptoKit` SAPISIDHASH generator.
- Sub-Task 2: `InnerTubeModels.swift` with polymorphic Decodable renderers.
- Sub-Task 3: `YTMusicClient.swift` implementing `fetchHome()`, `search()`, `fetchSearchSuggestions()`, `fetchNextQueue()`, and `fetchLyrics()`.
- Sub-Task 4: Unit/empirical tests validating SAPISIDHASH generation, model decoding, and endpoint communication.

## Interface Contracts
- See `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/PROJECT.md` § Interface Contracts (M1 ↔ M2).

## Code Layout Ownership
- `YouTubeMusicNative/Services/YTMusicClient.swift`
- `YouTubeMusicNative/Services/CookieSyncManager.swift`
- `YouTubeMusicNative/Services/InnerTubeModels.swift`
