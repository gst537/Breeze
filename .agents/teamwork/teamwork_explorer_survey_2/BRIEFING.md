# BRIEFING — 2026-11-02T16:43:00Z

## Mission
Technical Survey & Architecture Audit: Web Bridge, Playback State & Media Controls for YouTube Music macOS app.

## 🔒 My Identity
- Archetype: teamwork_explorer
- Roles: explorer, investigation, read-only analysis
- Working directory: /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey_2
- Original parent: 70207d25-373c-4bd4-a741-8bfda2ee95d5
- Milestone: Technical Survey & Architecture Audit

## 🔒 Key Constraints
- Read-only investigation — do NOT implement
- Scope: Web bridge, playback state tracking, playback controls, media keys/system integration, reliability & edge cases
- All findings backed by verified file paths, line numbers, and direct code citations

## Current Parent
- Conversation ID: 70207d25-373c-4bd4-a741-8bfda2ee95d5
- Updated: not yet

## Investigation State
- **Explored paths**:
  - `YouTubeMusicNative/App/WebViewManager.swift`
  - `YouTubeMusicNative/App/AppState.swift`
  - `YouTubeMusicNative/App/YouTubeMusicNativeApp.swift`
  - `YouTubeMusicNative/Networking/ProtocolModels.swift`
  - `YouTubeMusicNative/Networking/LocalWebSocketServer.swift`
  - `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift`
  - `YouTubeMusicNative/Views/*` (PopoverPlayerView, StatusItemView, ScrubberView, ArtworkImageView)
  - `YouTubeMusicExtension/*` (manifest.json, background.js, content.js, interceptor.js, SafariWebExtensionHandler.swift)
  - `Info.plist`, entitlements, project.yml, README.md
- **Key findings**:
  - Dual bridge architecture: built-in `WKWebView` + `WKScriptMessageHandler` ("ytmBridge") AND external Safari Web Extension + local WebSocket server (`127.0.0.1:49152`).
  - Playback state tracking is partial: tracks title, artist, album, artworkUrl, isPlaying, currentTime, duration, volume. Completely lacks `likeStatus`, `repeatMode`, `shuffle`, `videoId`, and `isAdPlaying`.
  - Native-to-web commands support basic togglePlay, play, pause, next, previous, seek, setVolume. Missing like/dislike, repeat mode cycle, shuffle toggle, relative seek, and mute.
  - Next/Previous button selectors check `#right-controls`, which is misplaced in YouTube Music DOM (they are in `#left-controls`).
  - System media integration is 100% missing: 0 occurrences of `MPRemoteCommandCenter` or `MPNowPlayingInfoCenter`. Hardware media keys (F7-F9), AirPods/Bluetooth headset controls, macOS Control Center, and Lock Screen media widgets are non-functional. Only custom Carbon hotkeys (`⌥⌘Space`, etc.) exist.
  - Critical edge case bug: `video.duration = NaN` serializes to `null` in JSON, causing Swift `JSONDecoder` to fail decoding non-optional `Double` and drop state updates during stream transitions.
  - Video DOM replacement in SPA loses event listeners because `hookVideo()` is only run once on initial load.
  - `timeupdate` in `WebViewManager.swift` is completely unthrottled, spamming IPC ~4 times/sec.
  - `WKUIDelegate` is missing, preventing popup windows (`window.open`), which can break Google Sign-In popups.
- **Unexplored areas**: None within the Web Bridge / Media Controls scope.

## Key Decisions Made
- Completed systematic code audit and verified evidence across all 15 source and asset files.
- Documenting complete 5-component handoff report.

## Artifact Index
- DISPATCH.md — incoming dispatch instructions
- BRIEFING.md — persistent working memory
- progress.md — liveness heartbeat
- handoff.md — final survey report
