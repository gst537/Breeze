# Handoff Report: Milestone 2 — System Media & Menu Integration

## 1. Observation

1. **System Now Playing Integration (`YouTubeMusicNative/Playback/NowPlayingManager.swift`)**:
   - Created `NowPlayingManager` singleton importing `MediaPlayer`, `AppKit`, and `Foundation`.
   - Populates `MPNowPlayingInfoCenter.default().nowPlayingInfo` with:
     - `MPMediaItemPropertyTitle = track.title`
     - `MPMediaItemPropertyArtist = track.artist`
     - `MPMediaItemPropertyAlbumTitle = track.album`
     - `MPMediaItemPropertyPlaybackDuration = track.duration`
     - `MPNowPlayingInfoPropertyElapsedPlaybackTime = track.currentTime`
     - `MPNowPlayingInfoPropertyPlaybackRate = track.isPlaying ? 1.0 : 0.0`
     - `MPNowPlayingInfoPropertyDefaultPlaybackRate = 1.0`
   - Asynchronously downloads album artwork via `URLSession.shared.dataTask`, caches downloaded images with `NSCache<NSString, NSImage>`, and sets `MPMediaItemArtwork(boundsSize: image.size) { _ in image }`. When `track.title` is empty, `nowPlayingInfo` is reset to `nil`.
   - Configures `MPRemoteCommandCenter.shared()` command handlers with enabled state and `.success` return values:
     - `playCommand` -> `AppState.shared.play()`
     - `pauseCommand` -> `AppState.shared.pause()`
     - `togglePlayPauseCommand` -> `AppState.shared.togglePlay()`
     - `nextTrackCommand` -> `AppState.shared.next()`
     - `previousTrackCommand` -> `AppState.shared.previous()`
     - `changePlaybackPositionCommand` -> `AppState.shared.seek(to: posEvent.positionTime)`
     - `likeCommand` -> `AppState.shared.toggleLike()`

2. **Native macOS Application Menu Bar (`YouTubeMusicNative/Menus/MenuManager.swift`)**:
   - Created `MenuManager: NSObject, NSMenuItemValidation` with `public static func setupMenu()`.
   - Builds complete `NSMenu` hierarchy and assigns to `NSApp.mainMenu` and `NSApp.windowsMenu`:
     - **App Menu ("YouTube Music")**: "About YouTube Music" (`orderFrontStandardAboutPanel:`), "Preferences…" (`⌘,`), "Hide YouTube Music" (`⌘H`), "Hide Others" (`⌥⌘H`), "Show All" (`unhideAllApplications:`), "Quit YouTube Music" (`⌘Q`).
     - **File Menu ("File")**: "Close Window" (`⌘W`), "Reload" (`⌘R`).
     - **Edit Menu ("Edit")**: Standard responder selectors for full web input editing compatibility: "Undo" (`undo:`, `⌘Z`), "Redo" (`redo:`, `⇧⌘Z`), "Cut" (`cut:`, `⌘X`), "Copy" (`copy:`, `⌘C`), "Paste" (`paste:`, `⌘V`), "Select All" (`selectAll:`, `⌘A`), all with `target = nil` so events route to WKWebView first responder.
     - **Playback Menu ("Playback")**: "Play / Pause" (`Space` / `⌘Space`), "Next Track" (`⌘→`), "Previous Track" (`⌘←`), "Like Track" (`⌘L`), "Toggle Shuffle" (`⌘S`), "Toggle Repeat" (`⌘T`).
     - **View Menu ("View")**: "Reload Page" (`⌘R`), "Actual Size" (`⌘0`), "Zoom In" (`⌘+`), "Zoom Out" (`⌘-`).
     - **Window Menu ("Window")**: "Minimize" (`⌘M`), "Zoom", "Bring All to Front".
   - Conforms to `NSMenuItemValidation` returning `true` to prevent unwarranted menu item auto-disabling.

3. **Carbon Global Hotkeys Expansion (`YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift`)**:
   - Retained existing hotkeys:
     - `⌥⌘Space` (keyCode 49): Play / Pause
     - `⌥⌘→` (keyCode 124): Next Track
     - `⌥⌘←` (keyCode 123): Previous Track
     - `⌥⌘↑` (keyCode 126): Volume Up (+5%)
     - `⌥⌘↓` (keyCode 125): Volume Down (-5%)
   - Added new hotkeys:
     - `⌥⌘L` (keyCode 37): Toggle Like / Dislike
     - `⌥⌘Y` (keyCode 16): Show / Hide Main Player Window
   - Added callbacks `onToggleLike` and `onToggleWindow` with dispatch handlers in `handleHotKey(id:)`.

4. **App Lifecycle & Reopen Handling (`YouTubeMusicNative/App/YouTubeMusicNativeApp.swift`)**:
   - Added `AppDelegate: NSObject, NSApplicationDelegate` bound via `@NSApplicationDelegateAdaptor(AppDelegate.self)`.
   - In `applicationDidFinishLaunching`: calls `MenuManager.setupMenu()` and `NowPlayingManager.shared.start()`.
   - In `applicationShouldHandleReopen(_:hasVisibleWindows:)`: calls `WebViewManager.shared.showPlayerWindow()` and returns `true`, enabling clicking the Dock or app icon to restore the player window.

5. **State Coordination Wiring (`YouTubeMusicNative/App/AppState.swift`)**:
   - Added `didSet` observer on `currentTrack` property to invoke `NowPlayingManager.shared.update(with: currentTrack)` on any track state changes.
   - Connected `hotkeyManager.onToggleLike` -> `toggleLike()` and `hotkeyManager.onToggleWindow` -> `togglePlayerWindow()`.
   - Implemented `togglePlayerWindow()` and `hidePlayerWindow()` with smart focus toggle.
   - In `server(_:didReceiveTrackState:)`: dispatches `currentTrack = state` to `DispatchQueue.main`.

6. **Xcode Project Synchronization & Compilation**:
   - Executed `xcodegen generate --spec project.yml`: clean 0 return code.
   - Executed `xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build`:
     `** CLEAN SUCCEEDED **`
     `** BUILD SUCCEEDED **`
     0 compiler errors, 0 compiler warnings.
   - Executed comprehensive automated test suite verifying menu hierarchy, standard selectors, Now Playing metadata properties, Remote Command handlers, and hotkey callbacks: all passed.

---

## 2. Logic Chain

1. **System Integration Requirement**:
   - By creating `NowPlayingManager` and hooking `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter` into `AppState.shared`, macOS Control Center, the lock screen widget, and hardware media keys (F7, F8, F9, AirPods) automatically control and reflect active playback.
2. **Menu Responder Chain Architecture**:
   - Standard macOS edit actions (`cut:`, `copy:`, `paste:`, `undo:`, `redo:`, `selectAll:`) require `target = nil` so that AppKit dispatches them along the responder chain to the first responder (the WKWebView content view).
   - Custom actions (`togglePlay`, `nextTrack`, `likeTrack`, etc.) set `target = MenuManager.shared` to ensure they execute regardless of window focus.
3. **Hotkey Accessibility**:
   - Carbon hotkeys (`RegisterEventHotKey`) operate globally across all macOS spaces without requiring macOS Accessibility permissions in System Settings. Adding keycodes 37 (`L`) and 16 (`Y`) provides global access for liking tracks and toggling window visibility.
4. **Project Consistency**:
   - Generating `YouTubeMusicNative.xcodeproj` through `xcodegen generate --spec project.yml` guarantees that newly created files under `YouTubeMusicNative/Menus/` and `YouTubeMusicNative/Playback/` are tracked deterministically in version control without manual project editing.

---

## 3. Caveats

- **YouTube Music DOM Rate Limits**: Media remote commands like `toggleLike()` invoke `evaluateJavaScript` against YouTube Music's web player DOM. If the user is logged out, the web view will show YouTube Music's sign-in modal rather than saving the like.
- **System Media Key Focus**: On macOS Sonoma and Sequoia, macOS prioritizes the application currently holding the system now playing session. Once playback starts in `YouTubeMusicNative`, `NowPlayingManager` claims this session.

---

## 4. Conclusion

Milestone 2 is complete and verified. The application now integrates natively with macOS system media controls, Control Center, lock screen widgets, full application menus with standard clipboard/shortcut responder chains, expanded Carbon hotkeys, and app reopen handlers.

---

## 5. Verification Method

To independently verify the implementation:

1. **Project Generation**:
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music
   xcodegen generate --spec project.yml
   ```
   *Expected outcome*: `Created project at /Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative.xcodeproj`.

2. **Clean Build**:
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music
   xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build
   ```
   *Expected outcome*: `** BUILD SUCCEEDED **` with 0 compiler errors and 0 compiler warnings.

3. **Source Inspection**:
   - Verify `YouTubeMusicNative/Playback/NowPlayingManager.swift` exports singleton `NowPlayingManager.shared`, configures `MPNowPlayingInfoCenter`, and registers `MPRemoteCommandCenter` commands.
   - Verify `YouTubeMusicNative/Menus/MenuManager.swift` installs `NSApp.mainMenu` with App, File, Edit (`cut:`, `copy:`, `paste:`, `selectAll:`), Playback, View, and Window menus.
   - Verify `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift` registers keycodes 37 (`⌥⌘L`) and 16 (`⌥⌘Y`).
   - Verify `YouTubeMusicNative/App/YouTubeMusicNativeApp.swift` implements `AppDelegate` with `applicationShouldHandleReopen`.
   - Verify `YouTubeMusicNative/App/AppState.swift` triggers `NowPlayingManager.shared.update(with:)` on `currentTrack.didSet`.
