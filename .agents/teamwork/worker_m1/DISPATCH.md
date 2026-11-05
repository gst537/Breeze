## 2026-11-05T15:06:29Z

You are a Worker subagent for Milestone 1: InnerTube API Client & WebKit Auth Bridge (R1).
Your working directory is: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/worker_m1
Your parent is: orchestrator (Conversation ID: 69308aaa-4fee-4929-b71d-7aee08ca0a33)

Read your mandatory inputs:
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/ORIGINAL_REQUEST.md
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/PROJECT.md
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/sub_orch_m1/SCOPE.md
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/explorer_survey_1/report.md

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Write ownership:
- YouTubeMusicNative/Services/YTMusicClient.swift
- YouTubeMusicNative/Services/CookieSyncManager.swift
- YouTubeMusicNative/Services/InnerTubeModels.swift
(Do NOT modify files owned by other milestones).

Objectives:
1. Implement `CookieSyncManager.swift`:
   - Conforms to `WKHTTPCookieStoreObserver` on `WKWebsiteDataStore.default().httpCookieStore`.
   - Extracts `SAPISID` / `__Secure-3PAPISID`, `LOGIN_INFO`, `SSID`, `SID`.
   - Generates dynamic cryptographic `Authorization: SAPISIDHASH {timestamp}_{digest}` header via Apple's native `CryptoKit.Insecure.SHA1(timestamp + " " + sapisid + " " + origin)` where origin is `"https://music.youtube.com"`.
   - Builds complete `Cookie` header string for outgoing URLRequests.
2. Implement `InnerTubeModels.swift`:
   - Typed Swift Codable models for InnerTube's polymorphic responses (`browse`, `search`, `music/get_search_suggestions`, `next`, `player`).
   - Resilient parsers mapping raw renderers into domain models (`CatalogShelf`, `CatalogCard`, `CatalogTrack`, `LyricLine`).
3. Implement `YTMusicClient.swift`:
   - Standalone URLSession-based client communicating directly with `https://music.youtube.com/youtubei/v1/` endpoints.
   - Required headers: `Content-Type: application/json`, `User-Agent` (Macintosh Safari), `Origin: https://music.youtube.com`, `X-YouTube-Client-Name: 67`, `X-YouTube-Client-Version: 1.20240101.01.00`, `Cookie`, `Authorization: SAPISIDHASH ...`.
   - Methods: `fetchHome()`, `search(query:filter:)`, `fetchSearchSuggestions(query:)`, `fetchNextQueue(videoId:playlistId:)`, `fetchLyrics(videoId:)`.
4. Run project generation and verification:
   - Run `xcodegen generate` to ensure new files are part of the target.
   - Run `./Tests/run_all_tests.sh` to verify build and regression safety.
5. Write your handoff report to:
   /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/worker_m1/handoff.md
   Document your build/test commands and output.
6. Send completion message to parent via send_message.
