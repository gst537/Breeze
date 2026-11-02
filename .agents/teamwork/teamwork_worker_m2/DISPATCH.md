## 2026-11-02T17:14:50Z

Task: Implement Milestone 2 — System Media & Menu Integration
You have exclusive write ownership of these files:
- YouTubeMusicNative/Playback/NowPlayingManager.swift (create)
- YouTubeMusicNative/Menus/MenuManager.swift (create)
- YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift
- YouTubeMusicNative/App/YouTubeMusicNativeApp.swift
- YouTubeMusicNative/App/AppState.swift
- project.yml and YouTubeMusicNative.xcodeproj (via xcodegen generate --spec project.yml)

Reference the detailed survey and blueprints at:
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey_3/handoff.md (Sections 5.1 & 5.4)
- /Users/tarungs/PERSONAL/Youtube_Music/.agents/teamwork/teamwork_explorer_survey_1/handoff.md

Specific Requirements:
1. Create `YouTubeMusicNative/Playback/NowPlayingManager.swift`:
   - Import `MediaPlayer`, `AppKit`, `Foundation`.
   - Singleton `NowPlayingManager.shared`.
   - Update `MPNowPlayingInfoCenter.default().nowPlayingInfo`:
     - Title, Artist, Album Title, Playback Duration, Elapsed Playback Time, Playback Rate (1.0 if isPlaying else 0.0), Default Playback Rate (1.0).
     - Download album art asynchronously, cache it, and set `MPMediaItemArtwork(boundsSize: image.size) { _ in image }`.
     - When track title is empty, set `nowPlayingInfo = nil`.
   - Set up `MPRemoteCommandCenter.shared()` command handlers:
     - `playCommand`, `pauseCommand`, `togglePlayPauseCommand` -> call `AppState.shared` methods.
     - `nextTrackCommand`, `previousTrackCommand` -> call `AppState.shared` methods.
     - `changePlaybackPositionCommand` -> scrub via `AppState.shared.seek(to:)`.
     - `likeCommand` -> call `AppState.shared.toggleLike()`.
     - Return `.success` on all registered commands.
   - Wire `NowPlayingManager.shared.update(with: track)` inside `AppState.swift` whenever `currentTrack` changes.

2. Create `YouTubeMusicNative/Menus/MenuManager.swift`:
   - Construct full macOS application menu bar:
     - App Menu: About, Preferences (`⌘,`), Hide (`⌘H`), Hide Others (`⌥⌘H`), Show All, Quit (`⌘Q`).
     - File Menu: Close Window (`⌘W`), Reload (`⌘R`).
     - Edit Menu: Standard responder selectors (`undo:`, `redo:`, `cut:`, `copy:`, `paste:`, `selectAll:`). This is CRITICAL so users can paste (`⌘V`) and copy (`⌘C`) in web text fields!
     - Playback Menu: Play/Pause (`Space`), Next (`⌘→`), Previous (`⌘←`), Like (`⌘L`), Toggle Shuffle (`⌘S`), Toggle Repeat (`⌘T`).
     - View Menu: Reload Page (`⌘R`), Actual Size (`⌘0`), Zoom In (`⌘+`), Zoom Out (`⌘-`).
     - Window Menu: Minimize (`⌘M`), Zoom, Bring All to Front.
   - Assign to `NSApp.mainMenu`.
   - Ensure menu items trigger actions on `AppState.shared` or `WebViewManager.shared`.

3. In `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift`:
   - Expand the registered Carbon hotkeys:
     - Preserve existing: `⌥⌘Space` (Play/Pause), `⌥⌘→` (Next), `⌥⌘←` (Prev), `⌥⌘↑` (Vol Up), `⌥⌘↓` (Vol Down).
     - Add `⌥⌘L` (Like / Unlike Track).
     - Add `⌥⌘Y` (Show / Hide Main Player Window).

4. In `YouTubeMusicNative/App/YouTubeMusicNativeApp.swift`:
   - Add `NSApplicationDelegate` / `@NSApplicationDelegateAdaptor(AppDelegate.self)` or initialize in `init()`:
     - Call `MenuManager.setupMenu()`.
     - Call `NowPlayingManager.shared.start()` / ensure listeners are active.
     - Handle `applicationShouldHandleReopen(_:hasVisibleWindows:)`: if user clicks app icon or reopens, call `WebViewManager.shared.showPlayerWindow()` and return `true`.

5. Project Sync & Build Verification:
   - Run `xcodegen generate --spec project.yml` to ensure any newly created directories/files are included in the Xcode project cleanly.
   - Run `xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build` to verify 0 compiler errors and 0 compiler warnings.
