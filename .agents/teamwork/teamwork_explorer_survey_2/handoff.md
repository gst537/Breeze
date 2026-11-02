# Technical Survey & Architecture Audit: Web Bridge, Playback State & Media Controls

**Working Directory**: `/Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey_2`  
**Target Codebase**: `/Users/tarungs/PERSONAL/Youtube_Music`  
**Date**: 2026-11-02  
**Author**: teamwork_explorer (Survey 2)

---

## 1. Observation

### 1.1 Dual Integration Architecture Overview
The repository contains two parallel communication mechanisms linking YouTube Music to Swift:
1. **Embedded WKWebView Application**: Managed by `WebViewManager.swift` inside target `YouTubeMusicNative`. It loads `https://music.youtube.com` into an `NSWindow` and uses `WKScriptMessageHandler` (`ytmBridge`) with injected JavaScript.
2. **Safari Web Extension Companion**: Implemented in target `YouTubeMusicExtension` (`manifest.json`, `interceptor.js`, `content.js`, `background.js`, `SafariWebExtensionHandler.swift`). It connects over WebSocket (`ws://127.0.0.1:49152`) to `LocalWebSocketServer.swift` in `YouTubeMusicNative`.

Both paths update `AppState.shared.currentTrack` and both receive commands when the user triggers playback actions.

---

### 1.2 WKWebView Setup, URL Loading & Script Injection
In `YouTubeMusicNative/App/WebViewManager.swift`:
- **Configuration & Persistence** (lines 19–22, 156–169):
  ```swift
  let config = WKWebViewConfiguration()
  let contentController = WKUserContentController()
  ...
  config.userContentController = contentController
  config.websiteDataStore = .default()
  config.allowsAirPlayForMediaPlayback = true
  webView = WKWebView(frame: .zero, configuration: config)
  webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15"
  webView.navigationDelegate = self
  if let url = URL(string: "https://music.youtube.com") {
      webView.load(URLRequest(url: url))
  }
  ```
- **Injected User Scripts** (lines 24–154):
  - Injected script 1 (`jsSource`): Script injected with `WKUserScript(source: jsSource, injectionTime: .atDocumentEnd, forMainFrameOnly: false)` (line 136).
  - Script handler: `contentController.add(self, name: "ytmBridge")` (line 138).
  - Injected script 2: Custom CSS injected at `.atDocumentEnd` suppressing promo banners:
    ```css
    ytmusic-mealbar-promo-renderer,
    ytmusic-banner-renderer,
    #upgrade-button,
    a[href*="music_premium"] {
        display: none !important;
    }
    ```
- **Window Handling** (lines 171–188, 283–289):
  - `NSWindow` is configured with `.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView`.
  - `window.titlebarAppearsTransparent = true; window.titleVisibility = .hidden; window.isReleasedWhenClosed = false`.
  - Delegate method `windowShouldClose` intercepts window close: `sender.orderOut(nil); return false` (playback continues when window is closed).
- **Delegates**:
  - `WKNavigationDelegate` is declared on `WebViewManager` (line 5), but **zero** protocol methods (`webView(_:didFailProvisionalNavigation:withError:)`, `webView(_:decidePolicyFor:decisionHandler:)`, etc.) are implemented.
  - `WKUIDelegate` is **not implemented** and not assigned.

---

### 1.3 Web-to-Native Playback State Bridging
- **Data Model** (`YouTubeMusicNative/Networking/ProtocolModels.swift:3–34`):
  ```swift
  public struct TrackState: Codable, Equatable {
      public var title: String
      public var artist: String
      public var album: String
      public var artworkUrl: String
      public var isPlaying: Bool
      public var currentTime: Double
      public var duration: Double
      public var volume: Double
  }
  ```
- **Web Telemetry Extraction** (`WebViewManager.swift:24–134`):
  - `navigator.mediaSession.metadata` getter/setter is hooked (lines 48–65) to capture `title`, `artist`, `album`, and highest-resolution artwork (`arr[arr.length - 1].src`).
  - `<video>` element hook (`hookVideo()`, lines 68–116):
    - Polled until `document.querySelector('video')` exists (line 71: `setTimeout(hookVideo, 800)`).
    - Event listeners: `'play'`, `'pause'`, `'timeupdate'`, `'volumechange'`.
    - Fallback DOM extraction (`extractDOM()`, lines 75–83): queries `ytmusic-player-bar .title`, `ytmusic-player-bar .byline`, `ytmusic-player-bar .image`.
  - Polling fallback (`setInterval`, lines 121–132): Runs every 1500ms checking `isPlaying !== currentState.isPlaying`.
  - Bridge posting (lines 37–41):
    ```javascript
    function postState() {
        if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmBridge) {
            window.webkit.messageHandlers.ytmBridge.postMessage(JSON.stringify(currentState));
        }
    }
    ```
- **Native Reception** (`WebViewManager.swift:265–280`):
  ```swift
  public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
      guard message.name == "ytmBridge",
            let jsonString = message.body as? String,
            let data = jsonString.data(using: .utf8) else {
          return
      }
      do {
          let state = try JSONDecoder().decode(TrackState.self, from: data)
          DispatchQueue.main.async {
              self.onTrackStateUpdate?(state)
          }
      } catch {
          print("[WebViewManager] Failed to decode track state: \(error)")
      }
  }
  ```
- **Safari Web Extension Path** (`interceptor.js`, `content.js`, `background.js`, `LocalWebSocketServer.swift`):
  - `interceptor.js` runs in `world: "MAIN"` at `document_start`.
  - Dispatches `CustomEvent('YTM_STATE_CHANGED')` -> `content.js` forwards to `background.js` -> `background.js` forwards over `ws://127.0.0.1:49152` -> `LocalWebSocketServer.swift:140-149` decodes JSON string and triggers `server(_:didReceiveTrackState:)` in `AppState.swift:115-117`.

---

### 1.4 Native-to-Web Playback Commands
In `WebViewManager.swift:203–262`:
- `togglePlay()` (line 204):
  `const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button'); if (btn) btn.click(); else { const v = document.querySelector('video'); if (v) v.paused ? v.play() : v.pause(); }`
- `play()` (line 216): clicks `#play-pause-button` or calls `v.play()`.
- `pause()` (line 228): clicks `#play-pause-button` or calls `v.pause()`.
- `next()` (line 238):
  `const btn = document.querySelector('.next-button') || document.querySelector('#right-controls .next-button'); if (btn) btn.click();`
- `previous()` (line 246):
  `const btn = document.querySelector('.previous-button') || document.querySelector('#right-controls .previous-button'); if (btn) btn.click();`
- `seek(to seconds: Double)` (line 254):
  `if (document.querySelector('video')) document.querySelector('video').currentTime = \(seconds);`
- `setVolume(_ volume: Double)` (line 259):
  `if (document.querySelector('video')) document.querySelector('video').volume = \(volume);`

In `AppState.swift:66–104`:
Every action updates local state optimistically, calls `webViewManager.<action>()`, and also broadcasts `server.send(command: ...)` to all connected Safari extensions.

---

### 1.5 Media Keys & System Integration
- **`MPRemoteCommandCenter`**: Direct grep across entire repository returns **0 results**.
- **`MPNowPlayingInfoCenter`**: Direct grep across entire repository returns **0 results**.
- **`MediaPlayer` framework**: Not imported in any file in the project.
- **Hardware Media Keys** (F7 / F8 / F9 / Touch Bar play/pause/skip): **Unbound**. Physical Mac media keys do not control playback.
- **macOS Control Center "Now Playing"**: **Unbound**. No metadata or playback position is reported to macOS.
- **macOS Lock Screen Media Controls**: **Unbound**.
- **Bluetooth Headset / AirPods**: **Unbound**. Single/double stem clicks do not trigger playback actions.
- **Existing Hotkey Implementation** (`YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift:1–129`):
  Uses legacy Carbon `RegisterEventHotKey` with signature `'YTMC'`:
  - `⌥ ⌘ Space`: `togglePlay`
  - `⌥ ⌘ →`: `nextTrack`
  - `⌥ ⌘ ←`: `previousTrack`
  - `⌥ ⌘ ↑`: `volumeUp` (+5%)
  - `⌥ ⌘ ↓`: `volumeDown` (-5%)

---

### 1.6 Missing State Attributes & Control Actions
1. **Like Status**:
   - `TrackState` contains no `likeStatus` (`"LIKE" | "DISLIKE" | "INDIFFERENT"`).
   - `WebViewManager.swift` and `interceptor.js` do not query `ytmusic-like-button-renderer` or dispatch like state.
   - No like/dislike command exists in `WebViewManager` or `ProtocolModels.OutboundCommand`.
2. **Repeat & Shuffle**:
   - `TrackState` contains no `repeatMode` (`"NONE" | "ONE" | "ALL"`) and no `isShuffled: Bool`.
   - No repeat or shuffle commands exist.
3. **Queue / Up Next / Track URL**:
   - No track video ID or share URL is captured.
   - Up Next queue is not exposed.
4. **Mute / Relative Seek**:
   - No mute toggle command.
   - No relative forward/backward seek command (only absolute seek).

---

### 1.7 Reliability & Edge Cases
1. **JSON NaN Parsing Bug**:
   - In HTML5 video, when a new track starts loading or buffering, `video.duration` is `NaN`.
   - In JavaScript, `JSON.stringify({ duration: NaN })` outputs `{"duration":null}`.
   - In Swift, `TrackState.duration` is non-optional `Double`.
   - Decoding fails with error: `typeMismatch(Swift.Double, Swift.DecodingError.Context(..., debugDescription: "Expected Double but found null value", ...))`.
   - Line 278 prints `[WebViewManager] Failed to decode track state: ...` and the state update is silently dropped.
2. **DOM Video Element Replacement in SPA**:
   - `hookVideo()` in `WebViewManager.swift` is executed once at document end (lines 68–116).
   - If the `<video>` element is destroyed and replaced during SPA routing, audio/video toggle, or ad playback, the old event listeners (`timeupdate`, `play`, `pause`, `volumechange`) are lost. The 1.5s `setInterval` fallback checks `video.paused !== currentState.isPlaying`, but never re-attaches the event listeners to the new `<video>`.
3. **Unthrottled `timeupdate` Event Flooding**:
   - In `WebViewManager.swift:99–104`, every `timeupdate` event (~4 per second) calls `postState()`.
   - Each event triggers `JSON.stringify`, cross-process WebKit message dispatch, `JSONDecoder`, and `@Published` property assignment, causing excessive CPU/IPC churn and continuous SwiftUI view re-renders.
4. **Missing `WKUIDelegate` for Google SSO**:
   - `WebViewManager` does not implement `WKUIDelegate.webView(_:createWebViewWith:for:windowFeatures:)`.
   - If Google Login or a third-party SSO flow triggers a popup window (`window.open`), `WKWebView` will silently discard it.
5. **Missing Navigation Delegates & Network Error Recovery**:
   - `WKNavigationDelegate` is declared, but no methods are implemented. If the app is opened while the Mac is offline, no error state, offline placeholder, or retry mechanism is provided.
6. **Selector Mismatch for Next/Previous Controls**:
   - In `WebViewManager.swift:240` and `248`, fallback selectors look in `#right-controls .next-button` and `#right-controls .previous-button`. On YouTube Music's web interface, player navigation controls reside in `#left-controls` (right controls are volume, repeat, shuffle, lyrics).
7. **App Nap & System Sleep / Wake**:
   - `YouTubeMusicNative` is configured as an accessory (`LSUIElement = true` in `Info.plist:26`).
   - Closing the window calls `orderOut(nil)` (`WebViewManager.swift:286`).
   - If playback is paused while the window is hidden, macOS puts the WebKit WebContent process into App Nap.
   - When waking from system sleep, video connections often stall or disconnect, but no `NSWorkspace.didWakeNotification` observer exists to check player health or refresh the stream.

---

## 2. Logic Chain

1. **Dual Bridge Structure (Observation 1.1) → Redundancy and Divergence Risk**:
   The app provides two paths: an embedded `WKWebView` and a Safari extension over WebSockets. Both report to `AppState.shared`. However, their injected scripts have diverged (e.g. `interceptor.js` throttles `timeupdate` to 500ms, while `WebViewManager.swift` does not throttle; `interceptor.js` listens to `durationchange`, while `WebViewManager.swift` does not).
2. **Missing System Media Integration (Observation 1.5) → Degraded Desktop Experience**:
   Without `MPRemoteCommandCenter` and `MPNowPlayingInfoCenter`, the app fails the core expectation of a macOS music player. Physical keyboard media keys, AirPods stem clicks, Touch Bar, Lock Screen, and Control Center widgets do not function. Users are forced to remember proprietary hotkeys (`⌥⌘Space`) or keep the menu bar popover open.
3. **Incomplete Playback State Model (Observations 1.3 & 1.6) → Functional Gaps**:
   Because `TrackState` and the web scraper omit `likeStatus`, `repeatMode`, and `shuffle`, the native UI cannot display or toggle these core YouTube Music features.
4. **JSON Serialization of NaN (Observation 1.7.1) → State Loss During Transitions**:
   When track transitions occur, HTML5 video duration evaluates to `NaN`. In JavaScript, `JSON.stringify({ duration: NaN })` produces `null`. Because `TrackState.duration` is a non-optional `Double`, Swift's `JSONDecoder` throws an unhandled error and drops the update, leaving `AppState` out of sync until a valid duration appears.
5. **Unthrottled `timeupdate` (Observation 1.7.3) → High Idle Resource Consumption**:
   Dispatching unthrottled `timeupdate` messages 4 times per second across the WebKit IPC bridge causes constant string allocations, JSON encoding/decoding, and SwiftUI redraws, reducing battery efficiency on laptops.
6. **Missing `WKUIDelegate` (Observation 1.7.4) → Authentication Failure Vulnerability**:
   Google authentication workflows that rely on popup windows (`window.open`) will fail silently in `WKWebView` unless `WKUIDelegate` intercepts and handles popup window creation.

---

## 3. Caveats

1. **YouTube Music Web DOM Stability**:
   YouTube Music's web client is proprietary Google code built with Polymer/Lit web components. DOM class names and custom element structures (e.g., `ytmusic-player-bar`, `ytmusic-like-button-renderer`) can change across Google deployments. Relying on `navigator.mediaSession` is the most stable approach for track metadata, while DOM scraping is required for like status, repeat, shuffle, and button clicks.
2. **Embedded WebView vs. Safari Extension Coexistence**:
   When both the embedded player window and a Safari tab with the companion extension run concurrently, `AppState` receives updates from both. Currently, `AppState` does not track source origin or deduplicate active playback sessions.
3. **DRM / Widevine in WKWebView**:
   Standard WKWebView on macOS supports Widevine for encrypted media playback when standard Safari user agent is provided, but high-res video streams or specific DRM-protected tracks occasionally behave differently than in full Safari.

---

## 4. Conclusion

The current web bridge and playback control architecture is functional as a proof-of-concept menu bar wrapper, but has several structural deficits that prevent it from being a reliable personal daily driver:

1. **Zero System Media Integration**: Complete absence of `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter`. macOS Control Center, Lock Screen, physical media keys (F7-F9), and AirPods/Bluetooth headphone controls are entirely unsupported.
2. **State & Control Blind Spots**: No support for Like/Dislike ratings, Repeat mode (off/all/one), Shuffle toggle, relative seeking, or track sharing.
3. **Critical Bridge Reliability Flaws**:
   - `duration: NaN` serializes to `null` and crashes JSON decoding in Swift during track load.
   - `timeupdate` fires unthrottled (~4/sec), wasting CPU and battery.
   - SPA video element replacement leaves event listeners orphaned.
   - Misplaced selectors (`#right-controls`) for next/previous buttons.
4. **Desktop Browser Deficiencies**: Missing `WKUIDelegate` (breaks auth popups) and missing navigation error handling.

### High-Impact Architectural Improvements Needed:
1. **Implement `SystemMediaManager`**:
   - Bind `MPNowPlayingInfoCenter.default().nowPlayingInfo` with title, artist, album, duration, elapsed time, playback rate, and `MPMediaItemArtwork`.
   - Register `MPRemoteCommandCenter.shared()` handlers for play, pause, togglePlayPause, nextTrack, previousTrack, changePlaybackPosition, like, and dislike.
2. **Harden the Web-to-Native Bridge Script**:
   - Throttle `timeupdate` to 500ms or 1000ms.
   - Guard `duration` in JS: `const duration = (video.duration && !isNaN(video.duration)) ? video.duration : 0`.
   - Make `duration` in Swift `TrackState` default to 0 or provide custom decoding.
   - Use `MutationObserver` on `ytmusic-player-bar` or re-query `video` to handle SPA element re-creation.
   - Correct next/previous button selectors to `#left-controls .next-button, ytmusic-player-bar .next-button`.
3. **Expand Protocol Models & Native UI**:
   - Add `likeStatus: String` (`"LIKE" | "DISLIKE" | "INDIFFERENT"`), `repeatMode: String`, `isShuffled: Bool` to `TrackState`.
   - Add native buttons for Like/Dislike, Repeat, and Shuffle in `PopoverPlayerView`.
4. **Implement `WKUIDelegate` & Navigation Recovery in `WebViewManager`**:
   - Handle popup windows for login.
   - Enable `webView.isInspectable = true` on macOS 13.3+ for diagnostics.

---

## 5. Verification Method

To independently verify all findings and claims in this report:

1. **Inspect Code Locations**:
   - `YouTubeMusicNative/App/WebViewManager.swift`: lines 24–169 (WKWebView config, JS injection), lines 204–262 (native controls), lines 265–280 (WKScriptMessageHandler).
   - `YouTubeMusicNative/App/AppState.swift`: lines 36–41 (bridge listener), lines 66–104 (actions), lines 115–122 (WebSocket delegate).
   - `YouTubeMusicNative/Networking/ProtocolModels.swift`: lines 3–34 (`TrackState`), lines 36–58 (`OutboundCommand`).
   - `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift`: lines 72–76 (Carbon hotkeys).
   - `YouTubeMusicExtension/Resources/interceptor.js`: lines 13–78, 81–144 (Extension JS hooks).

2. **Verify Absence of System Media Frameworks**:
   Run grep across the repository:
   ```bash
   grep -rn "MPRemoteCommandCenter" /Users/tarungs/PERSONAL/Youtube_Music/
   grep -rn "MPNowPlayingInfoCenter" /Users/tarungs/PERSONAL/Youtube_Music/
   grep -rn "MediaPlayer" /Users/tarungs/PERSONAL/Youtube_Music/
   ```
   *Expected output*: 0 matching lines found.

3. **Verify Clean Project Build**:
   Execute:
   ```bash
   xcodebuild -project /Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative.xcodeproj -scheme YouTubeMusicNative build
   ```
   *Expected output*: `** BUILD SUCCEEDED **`.

4. **Verify JSON NaN Decoding Failure Condition**:
   In Swift, evaluate decoding `{"title":"","artist":"","album":"","artworkUrl":"","isPlaying":false,"currentTime":0,"duration":null,"volume":1}` into `TrackState`:
   *Expected result*: `JSONDecoder` throws `Swift.DecodingError.typeMismatch` because `duration` is typed as non-optional `Double`.
