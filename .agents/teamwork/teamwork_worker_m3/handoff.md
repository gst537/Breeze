# Milestone 3 Handoff Report: Desktop UI & Multitasking Features

## 1. Observation

Direct inspection of code, project generation, and verification commands yielded the following verified baseline:

1. **System Track Notifications (`NotificationManager.swift`)**:
   - Created `YouTubeMusicNative/Notifications/NotificationManager.swift`.
   - Utilizes `UserNotifications` framework (`UNUserNotificationCenter`).
   - Configures authorization request for `[.alert, .sound]`.
   - Reads `UserDefaults.standard.bool(forKey: "enableNotifications")`, defaulting to `true` when unset.
   - Debounces track notification delivery by `track.title + track.artist` to eliminate repeated notifications during continuous playback elapsed time updates.
   - Asynchronously downloads artwork to a unique temporary directory (`NSTemporaryDirectory()`) and attaches via `UNNotificationAttachment(identifier: "artwork", url: targetURL, options: nil)`.
   - Conforms to `UNUserNotificationCenterDelegate` returning `[.banner, .sound]` on `willPresent` to enable foreground notifications.
   - Wired in `YouTubeMusicNative/App/AppState.swift:8-13`:
     ```swift
     @Published public var currentTrack: TrackState = .empty {
         didSet {
             NowPlayingManager.shared.update(with: currentTrack)
             NotificationManager.shared.notifyTrackChange(track: currentTrack)
         }
     }
     ```

2. **Mini Player Floating Window & SwiftUI View**:
   - Created `YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift`:
     - Implements singleton `shared`.
     - Initializes `NSWindow(contentRect: NSRect(x: 200, y: 200, width: 330, height: 110), styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)`.
     - Window properties: `window.level = .floating`, `window.titlebarAppearsTransparent = true`, `window.titleVisibility = .hidden`, `window.isMovableByWindowBackground = true`, `window.setFrameAutosaveName("YTMMiniPlayerWindow")`, `window.isReleasedWhenClosed = false`.
     - Window delegate implements `windowShouldClose(_:)` returning `false` and ordering out the window.
     - Provides `toggle()`, `show()`, and `hide()` methods.
   - Created `YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift`:
     - Translucent `.ultraThinMaterial` SwiftUI view bound to `AppState.shared`.
     - Left: `ArtworkImageView(urlString: appState.currentTrack.artworkUrl, size: 74)`.
     - Right: Track title (font size 13, semibold), artist (font size 11), interactive `ScrubberView`, and control buttons (Like/Unlike heart button, Previous, Play/Pause, Next, Open Full Window).
   - Wired Carbon hotkey `⌥⌘M` (virtual key code 46 `kVK_ANSI_M`) in `GlobalHotkeyManager.swift:87` and `AppState.swift:76`.
   - Wired File menu item "Mini Player" (`⇧⌘M`) in `MenuManager.swift:84-90`.

3. **PopoverPlayerView Controls Expansion**:
   - Updated `YouTubeMusicNative/Views/PopoverPlayerView.swift`:
     - Added Like button reflecting `appState.currentTrack.likeStatus` (heart.fill when `"LIKE"` in red, heart in secondary otherwise) invoking `appState.toggleLike()`.
     - Added Shuffle button reflecting `appState.currentTrack.isShuffled` invoking `appState.toggleShuffle()`.
     - Added Repeat button reflecting `appState.currentTrack.repeatMode` (`"NONE"`, `"ONE"`, `"ALL"`) invoking `appState.toggleRepeat()`.
     - Added Mini Player button in header invoking `MiniPlayerWindowController.shared.toggle()`.

4. **Notch-Adaptive StatusItemView Preference**:
   - Updated `YouTubeMusicNative/Views/StatusItemView.swift`:
     - Added `@AppStorage("showTrackTitleInMenuBar") private var showTrackTitleInMenuBar: Bool = true`.
     - When `showTrackTitleInMenuBar` is `false`, displays icon only to preserve menu bar width on MacBook notch displays.

5. **Window Frame Autosave & Minimum Dimensions**:
   - Updated `YouTubeMusicNative/App/WebViewManager.swift:307-308`:
     ```swift
     window.minSize = NSSize(width: 800, height: 600)
     window.setFrameAutosaveName("YTMMainWindow")
     ```

6. **Xcode Project Generation**:
   - Tool Command: `xcodegen generate --spec project.yml`
   - Output: `Created project at /Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative.xcodeproj`
   - Return code: 0.

7. **Clean Build Verification**:
   - Tool Command: `xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build`
   - Output: `** CLEAN SUCCEEDED **`, `** BUILD SUCCEEDED **`
   - Compiler errors: 0
   - Compiler warnings: 0
   - Return code: 0.

8. **Empirical Test Suite Execution**:
   - Created test suite: `Tests/EmpiricalTests/Milestone3EmpiricalTests.swift`
   - Execution: Compiled and executed against `YouTubeMusicNative.debug.dylib`
   - Result:
     ```
     Empirical Test Suite Summary:
       Total Passed: 44
       Total Failed: 0
     ALL MILESTONE 3 EMPIRICAL TESTS PASSED.
     ```

---

## 2. Logic Chain

1. **System Notifications Requirement**:
   - *Premise*: When music changes in background while user is in other applications, desktop notification alerts the user to the track, artist, and album with artwork.
   - *Evidence*: `NotificationManager.swift` observes track updates, requests `.alert, .sound` authorization, downloads artwork via `URLSession.downloadTask`, and schedules `UNNotificationRequest`.
   - *Inference*: By filtering empty titles and checking `track.title + track.artist != lastNotifiedKey`, timeupdate ticks do not spam notification banners. Defensively guarding `Bundle.main.bundleIdentifier != nil` guarantees safety in unit test environments.

2. **Multitasking Mini Player Requirement**:
   - *Premise*: Listeners require a compact, always-on-top desktop widget for passive listening.
   - *Evidence*: `MiniPlayerWindowController` sets `level = .floating`, dimensions `330 x 110`, and `setFrameAutosaveName("YTMMiniPlayerWindow")`.
   - *Inference*: Binding `MiniPlayerView` to `AppState.shared` ensures instant bidirectional synchronization with the main web player, popover player, menu bar extra, system media center, and hotkeys.

3. **Menu Bar and Popover Control Parity**:
   - *Premise*: Daily driver music controls require instant curation (Like, Shuffle, Repeat) without bringing the full web window to the foreground.
   - *Evidence*: `PopoverPlayerView.swift` incorporates Like toggle, Shuffle toggle, Repeat toggle, and Mini Player pop-out button.
   - *Inference*: These actions wire directly to `AppState` methods (`toggleLike()`, `toggleShuffle()`, `toggleRepeat()`, `toggleMiniPlayer()`), maintaining state across all client interfaces.

4. **Window Geometry Persistence**:
   - *Premise*: Resizing and moving the main YouTube Music window should persist across launches.
   - *Evidence*: `WebViewManager.setupWindow()` sets `window.setFrameAutosaveName("YTMMainWindow")` and enforces `minSize = NSSize(width: 800, height: 600)`.
   - *Inference*: macOS `NSWindow` subsystem automatically persists and restores window coordinates to `UserDefaults`.

---

## 3. Caveats

- **macOS System Notification Permissions**: System notification delivery requires the user to allow notifications when prompted by macOS. If notification permissions are disabled in macOS System Settings > Notifications > YouTube Music, banners will be suppressed by the OS.
- **Artwork Download Latency**: In poor network conditions, artwork download tasks may time out; `NotificationManager` safely falls back to delivering the text-only notification banner without attachment.

---

## 4. Conclusion

Milestone 3 is complete and fully verified. The desktop UI and multitasking features are implemented with zero compiler errors, zero compiler warnings, zero facades, and 44 passing empirical tests.

---

## 5. Verification Method

To independently verify this implementation:

1. **Project Generation**:
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music
   xcodegen generate --spec project.yml
   ```
   *Expected outcome*: `Created project at /Users/tarungs/PERSONAL/Youtube_Music/YouTubeMusicNative.xcodeproj`.

2. **Clean Compilation**:
   ```bash
   xcodebuild -scheme YouTubeMusicNative -configuration Debug clean build
   ```
   *Expected outcome*: `** BUILD SUCCEEDED **` with exit code 0.

3. **Empirical Test Suite Execution**:
   ```bash
   swiftc -parse-as-library \
     -I /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug \
     /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib \
     -Xlinker -rpath -Xlinker /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug/YouTubeMusicNative.app/Contents/MacOS \
     Tests/EmpiricalTests/Milestone3EmpiricalTests.swift -o /tmp/m3_empirical_test && /tmp/m3_empirical_test
   ```
   *Expected outcome*: `Total Passed: 44, Total Failed: 0, ALL MILESTONE 3 EMPIRICAL TESTS PASSED.`
