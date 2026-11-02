# Technical Survey & Feature Opportunity Assessment: Daily Driver Desktop Features & UX

## 1. Observation

Direct code analysis of `YouTubeMusicNative.xcodeproj` and surrounding source files reveals the following verified baseline:

### 1.1 Existing Desktop Architecture & Capabilities
1. **Window Management**:
   - `YouTubeMusicNative/App/WebViewManager.swift:172-188`: The main player window is an `NSWindow` created programmatically:
     ```swift
     let window = NSWindow(
         contentRect: NSRect(x: 100, y: 100, width: 1100, height: 750),
         styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
         backing: .buffered,
         defer: false
     )
     window.center()
     window.title = "YouTube Music"
     window.titlebarAppearsTransparent = true
     window.titleVisibility = .hidden
     window.isReleasedWhenClosed = false
     window.contentView = webView
     window.delegate = self
     ```
   - Closing the window calls `sender.orderOut(nil)` in `windowShouldClose` (`WebViewManager.swift:284-288`), successfully keeping audio alive.
   - **Absence**: There is NO `frameAutosaveName` set. The window position and dimensions snap back to default on restart.
   - **Absence**: There are no native back/forward navigation buttons, reload controls, or URL/title indicators. The traffic lights (close, minimize, zoom) sit directly over web content without a native top toolbar.

2. **System Application & Menu Integration**:
   - `YouTubeMusicNative/Info.plist:25-26`:
     ```xml
     <key>LSUIElement</key>
     <true/>
     ```
   - `YouTubeMusicNative/App/YouTubeMusicNativeApp.swift:14-21`:
     ```swift
     var body: some Scene {
         MenuBarExtra {
             PopoverPlayerView(appState: appState)
         } label: {
             StatusItemView(appState: appState)
         }
         .menuBarExtraStyle(.window)
     }
     ```
   - **Absence**: Because `LSUIElement` is `true` and the SwiftUI App does not register `.commands` or set `NSApp.mainMenu`, there is **no native macOS menu bar** (Application, File, Edit, Playback, View, Window, Help).
   - **Consequence**: Standard keyboard operations in the web view fail or have no responder target:
     - `Cmd+W` does not hide/close the window.
     - `Cmd+Q` does not quit the application.
     - `Cmd+R` does not reload the page.
     - Standard clipboard editing shortcuts (`Cmd+C`, `Cmd+V`, `Cmd+X`, `Cmd+A`) in the YouTube Music search bar do not route through standard `NSResponder` edit actions.

3. **System Now Playing & Media Remote Integration**:
   - Grep search for `MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`, or `MediaPlayer` in `/Users/tarungs/PERSONAL/Youtube_Music` yields **zero occurrences**.
   - **Absence**: The app has no integration with macOS System Now Playing:
     - macOS Control Center "Now Playing" widget does not display track metadata or cover artwork.
     - macOS Lock Screen (Sonoma / Sequoia) does not display playback controls or track scrubber.
     - MacBook Touch Bar does not display scrubber or controls.
     - Hardware media keys (AirPods stem squeeze, headphone play/pause, Bluetooth car controls) do not route to the app unless it happens to hold arbitrary web focus.

4. **Desktop Notifications**:
   - Grep search for `UserNotifications` or `NSUserNotification` in `/Users/tarungs/PERSONAL/Youtube_Music` yields **zero occurrences**.
   - **Absence**: No notifications are fired when a song begins or changes in the background.

5. **Menu Bar Status Item & Popover Experience**:
   - `YouTubeMusicNative/Views/StatusItemView.swift:11-29`:
     ```swift
     HStack(spacing: 5) {
         Image(systemName: appState.currentTrack.isPlaying ? "play.circle.fill" : "music.note")
             .foregroundColor(appState.isConnected ? (appState.currentTrack.isPlaying ? .red : .primary) : .secondary)
             .font(.system(size: 13, weight: .semibold))

         if appState.isConnected && !appState.currentTrack.title.isEmpty {
             Text(truncatedTitle(appState.currentTrack.title))
                 .font(.system(size: 12, weight: .medium))
                 .lineLimit(1)
         }
     }
     ```
     - Truncates title to 20 characters + ellipsis (`prefix(20) + "…"`).
     - **Issue**: Displays text unconditionally during playback. On MacBooks with a notch (14"/16" Pro, M2/M3 Air), this wastes scarce menu bar width and can cause macOS to clip or hide the icon. No user option exists to switch between "Icon only", "Icon + Title", or "Marquee".
   - `YouTubeMusicNative/Views/PopoverPlayerView.swift`:
     - Displays artwork, title, artist, album, interactive scrubber, play/pause, prev/next, and volume slider.
     - **Absence**: Lacks critical daily driver playback controls:
       - No "Like / Thumbs Up" button (essential for YTM algorithm training).
       - No "Shuffle" or "Repeat" (Off, All, One) controls.
       - No Mini Player toggle button.
       - No Preferences/Settings button.
       - No Sleep Timer.

6. **Mini Player / Compact Floating Mode**:
   - Grep search for "mini" or floating window modes in the project yields **zero results**.
   - **Absence**: There is no compact, always-on-top floating player for multitasking while coding or browsing.

7. **Global Hotkeys**:
   - `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift:64-77`:
     - Hardcoded Carbon hotkeys:
       - `⌥ ⌘ Space`: Play / Pause (Key code 49)
       - `⌥ ⌘ →`: Next Track (Key code 124)
       - `⌥ ⌘ ←`: Previous Track (Key code 123)
       - `⌥ ⌘ ↑`: Volume Up (Key code 126)
       - `⌥ ⌘ ↓`: Volume Down (Key code 125)
     - **Limitations**: Hotkeys are hardcoded in Swift and cannot be customized by the user. If `⌥ ⌘ Space` conflicts with another global utility (Raycast, Alfred, 1Password, or Spotlight), there is no resolution mechanism. Hotkeys for Like (`⌥ ⌘ L`), Mini Player toggle (`⌥ ⌘ M`), and Show/Hide Player (`⌥ ⌘ Y`) are absent.

8. **Web Script Bridge & DOM State Extraction**:
   - `YouTubeMusicNative/App/WebViewManager.swift:24-134` and `YouTubeMusicExtension/Resources/interceptor.js:13-144`:
     - Tracks state model:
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
     - **Absence**: Does not capture `likeStatus` (whether the track is liked, disliked, or neutral), `isShuffle`, `repeatMode`, or web navigation ability (`canGoBack`, `canGoForward`).

9. **Upsell & Banner Suppression**:
   - `YouTubeMusicNative/App/WebViewManager.swift:140-155` and `YouTubeMusicExtension/Resources/clean-player.css:4-10`:
     - Suppresses `ytmusic-mealbar-promo-renderer`, `ytmusic-banner-renderer`, `#upgrade-button`, `a[href*="music_premium"]`.
     - **Gap**: Does not suppress mobile app download prompts, redundant scrollbars, or optimize player bar sizing for desktop.

---

## 2. Logic Chain

From the observations above, we deduce the following technical conclusions regarding daily driver usability:

1. **Gap 1: Disconnected from macOS Ecosystem (Now Playing & Media Keys)**
   - *Premise*: Daily driver music listeners expect macOS Control Center, the lock screen, Touch Bar, AirPods controls, and physical media keys (F7, F8, F9) to seamlessly control audio.
   - *Evidence*: `MPNowPlayingInfoCenter` and `MPRemoteCommandCenter` are not invoked anywhere in `YouTubeMusicNative`.
   - *Inference*: By importing `MediaPlayer.framework` (native in macOS 13.0+) and creating a `NowPlayingManager` that hooks into `AppState.currentTrack`, we can publish metadata (`MPMediaItemPropertyTitle`, `MPMediaItemPropertyArtist`, `MPMediaItemPropertyArtwork`, `MPNowPlayingInfoPropertyElapsedPlaybackTime`) and register remote commands (`playCommand`, `pauseCommand`, `togglePlayPauseCommand`, `nextTrackCommand`, `previousTrackCommand`, `changePlaybackPositionCommand`, `likeCommand`). This requires zero third-party packages and has zero break-risk from web DOM updates.

2. **Gap 2: Lack of Native macOS Menu Bar and Keyboard Shortcuts**
   - *Premise*: On macOS, power users rely on standard menu shortcuts (`Cmd+W`, `Cmd+Q`, `Cmd+R`, `Cmd+F`, `Cmd+C`, `Cmd+V`, `Cmd+Z`, `Space`).
   - *Evidence*: `LSUIElement` is `true` in `Info.plist`, and `YouTubeMusicNativeApp` only defines a `MenuBarExtra` scene.
   - *Inference*: The app lacks an `NSMenu` for `NSApp.mainMenu`. By constructing standard macOS menus (YouTube Music, File, Edit, Playback, View, Window, Help) and setting `NSApp.mainMenu` (or using SwiftUI `.commands`), standard clipboard actions will work in the WKWebView search input, and standard keyboard shortcuts will function naturally. Furthermore, toggling `NSApp.setActivationPolicy` between `.regular` (when the main window is focused) and `.accessory` (when running exclusively in the menu bar) allows users to choose whether they want a Dock icon.

3. **Gap 3: Missing Ambient Awareness (macOS Notifications)**
   - *Premise*: When working across multiple desktops or full-screen apps (Xcode, terminal, Figma), users need to know what song started playing without switching windows.
   - *Evidence*: No `UNUserNotificationCenter` integration exists in the app.
   - *Inference*: Using `UserNotifications.framework`, a `NotificationManager` can subscribe to `AppState.$currentTrack`. When the track title or artist changes, it fetches the album art image, writes it to a temporary file, and presents a rich banner notification containing the title, artist, album, and artwork. A user preference (`showTrackChangeNotifications`) ensures users can disable this if preferred.

4. **Gap 4: Multitasking Friction (Lack of Mini Player)**
   - *Premise*: A full 1100x750 window occupies too much desktop real estate for passive listening, but opening the menu bar popover requires clicking the top-right notch area.
   - *Evidence*: No secondary floating window exists.
   - *Inference*: A dedicated compact floating window (`NSWindow` with `level = .floating`, dimension ~300x105, `.ultraThinMaterial` background) showing artwork, song title, artist, progress scrubber, and mini controls solves the multitasking requirement. It can be toggled via hotkey (`⌥ ⌘ M`), menu bar popover button, or main window menu.

5. **Gap 5: Limited In-Player Curation (Like / Shuffle / Repeat)**
   - *Premise*: YouTube Music is personalized through user likes. If a user cannot like a song from the menu bar popover, mini player, or a global hotkey, they must bring the full web window to front, find the like button, and click it.
   - *Evidence*: `TrackState` lacks `likeStatus`, `isShuffle`, and `repeatMode`. `WebViewManager` lacks methods to toggle like/dislike/shuffle/repeat.
   - *Inference*: The web DOM in `ytmusic-player-bar` exposes `#button-shape-like` and `like-status`. Injecting lightweight observers and click handlers into `WebViewManager` bridges `isLiked`, `isShuffle`, and `repeatMode` directly into native Swift.

6. **Gap 6: Window Ergonomics & State Loss**
   - *Premise*: Users configure their window size and placement to fit their monitor setup. Resetting window frame to (100, 100, 1100, 750) on every launch is frustrating.
   - *Evidence*: `window.setFrameAutosaveName` is missing in `WebViewManager.swift:172-188`.
   - *Inference*: Setting `window.setFrameAutosaveName("YTMMainWindow")` automatically persists and restores window geometry via macOS `UserDefaults`.

---

## 3. Comprehensive Feature Opportunity Evaluation

### Feature A: Native System Now Playing (MPNowPlayingInfoCenter & MPRemoteCommandCenter)
- **What it delivers**:
  - Full integration with macOS Control Center "Now Playing" module.
  - Native lock screen widget on macOS Sonoma and Sequoia with live artwork, time scrubber, and playback controls.
  - Native Touch Bar scrubber and media controls on supported MacBook Pros.
  - Automatic routing of hardware media keys, Bluetooth headphones (AirPods stem squeeze, Sony WH-1000XM, Bose), and keyboard play/pause keys.
- **Architecture**:
  - Create `YouTubeMusicNative/Playback/NowPlayingManager.swift`.
  - Listen to `appState.$currentTrack`.
  - Maintain `MPNowPlayingInfoCenter.default().nowPlayingInfo`:
    - `MPMediaItemPropertyTitle = track.title`
    - `MPMediaItemPropertyArtist = track.artist`
    - `MPMediaItemPropertyAlbumTitle = track.album`
    - `MPMediaItemPropertyPlaybackDuration = track.duration`
    - `MPNowPlayingInfoPropertyElapsedPlaybackTime = track.currentTime`
    - `MPNowPlayingInfoPropertyPlaybackRate = track.isPlaying ? 1.0 : 0.0`
    - `MPMediaItemPropertyArtwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }`
  - Register `MPRemoteCommandCenter.shared()` targets:
    - `playCommand`, `pauseCommand`, `togglePlayPauseCommand`
    - `nextTrackCommand`, `previousTrackCommand`
    - `changePlaybackPositionCommand` (scrubbing from lock screen or Control Center slider!)
    - `likeCommand` and `dislikeCommand`

### Feature B: Rich macOS Notifications on Track Change
- **What it delivers**:
  - Clean, unobtrusive banner notification whenever a new track starts playing.
  - Displays high-resolution album artwork thumbnail, track title, artist name, and album.
  - Option to notify only when the main window is not active or hidden.
- **Architecture**:
  - Create `YouTubeMusicNative/Notifications/NotificationManager.swift`.
  - Request `UNUserNotificationCenter` authorization for `.alert`.
  - Maintain track ID / title hash to debounce rapid track skips.
  - Cache and write downloaded artwork to temporary disk storage (`FileManager.default.temporaryDirectory`), then attach via `UNNotificationAttachment`.
  - User toggle: `UserDefaults.standard.bool(forKey: "enableTrackNotifications")`.

### Feature C: Menu Bar Player Enhancements
- **What it delivers**:
  - **Notch-Adaptive Status Item**: Preference to select:
    1) "Icon only" (minimalist animated dot / musical note)
    2) "Icon + Track Title" (truncated)
    3) "Icon + Artist - Title"
  - **Enhanced Popover Player**:
    - Add "Like / Thumbs Up" button with real-time filled/outline state.
    - Add "Shuffle" and "Repeat" mode toggle buttons.
    - Add "Mini Player" button to quickly detach into floating mode.
    - Add "Sleep Timer" quick selector (15m, 30m, 45m, 60m, End of Track).
    - Add Settings gear icon.

### Feature D: Mini Player / Compact Floating "Always on Top" Mode
- **What it delivers**:
  - Sleek, compact floating widget (~300 x 105 pt) positioned on the screen.
  - `NSWindow.level = .floating` (stays visible above IDE, browser, or terminal).
  - High-res artwork on the left (76x76 pt) with subtle drop shadow.
  - Track title, artist, interactive scrubber, play/pause, prev/next, and like buttons on the right.
  - Hover action: controls smoothly appear on hover; compact minimalist view when idle.
  - Window frame autosave: remembers exact pinned position on screen.
  - Shortcut to toggle: `⌥ ⌘ M` or menu item.

### Feature E: Configurable Global Hotkeys
- **What it delivers**:
  - Carbon-based global hotkeys that work across macOS without requiring accessibility permissions.
  - Expanded hotkey catalog:
    - Play / Pause: default `⌥ ⌘ Space`
    - Next Track: default `⌥ ⌘ →`
    - Previous Track: default `⌥ ⌘ ←`
    - Volume Up (+5%): default `⌥ ⌘ ↑`
    - Volume Down (-5%): default `⌥ ⌘ ↓`
    - **Like / Unlike Track**: default `⌥ ⌘ L` (New)
    - **Toggle Mini Player**: default `⌥ ⌘ M` (New)
    - **Show / Hide Main Player**: default `⌥ ⌘ Y` (New)
    - **Mute / Unmute**: default `⌥ ⌘ 0` (New)
  - Configurable hotkey storage in `UserDefaults` allowing users to remap any conflicting shortcuts.

### Feature F: Native macOS Menus & Keyboard Shortcuts
- **What it delivers**:
  - Full `NSApp.mainMenu` structure:
    - **YouTube Music**: About YouTube Music, Preferences (`Cmd+,`), Hide (`Cmd+H`), Hide Others (`⌥Cmd+H`), Quit (`Cmd+Q`).
    - **File**: Close Window (`Cmd+W`), Mini Player (`Cmd+Shift+M`), Reset Web Cache.
    - **Edit**: Undo (`Cmd+Z`), Redo (`⇧Cmd+Z`), Cut (`Cmd+X`), Copy (`Cmd+C`), Paste (`Cmd+V`), Select All (`Cmd+A`).
    - **Playback**: Play/Pause (`Space`), Next (`Cmd+Right`), Previous (`Cmd+Left`), Volume Up (`Cmd+Up`), Volume Down (`Cmd+Down`), Like (`Cmd+L`), Shuffle (`Cmd+S`), Repeat (`Cmd+T`).
    - **View**: Reload Page (`Cmd+R`), Actual Size (`Cmd+0`), Zoom In (`Cmd+=`), Zoom Out (`Cmd+-`), Toggle Mini Player, Full Screen (`Ctrl+Cmd+F`).
    - **Window**: Minimize (`Cmd+M`), Zoom, Bring All to Front.
  - Activation policy option: Option in Preferences to "Show in Dock" (regular app) or "Menu Bar only" (accessory app).

### Feature G: Quality of Life (QoL) Enhancements
- **Window Geometry Persistence**: Save/restore main window position and size (`setFrameAutosaveName`).
- **Native Top Navigation Toolbar**: Minimalist back (`<`) and forward (`>`) navigation buttons, reload button, and clean drag handle so the window can be moved without clicking web elements.
- **Sleep Timer**: Countdown timer (15, 30, 45, 60 minutes or End of Track) that smoothly fades volume down to 0 over 5 seconds and pauses playback.
- **Enhanced Ad & Banner Suppression**: Additional CSS rules to suppress "Get YouTube Music Premium", mobile app banners, and fix dark mode scrollbar styling.
- **Lyrics View**: Web DOM bridge to toggle and extract the currently displayed lyrics from `ytmusic-player-page`.
- **Discord Rich Presence (RPC)**: Optional background client connecting to Discord local IPC socket (`/tmp/discord-ipc-0`) to display "Listening to [Song] by [Artist]" with elapsed time and artwork.

---

## 4. Prioritization & Feasibility Matrix

We rank each proposed feature across four dimensions:
- **Impact (1 to 5)**: Value delivered toward feeling like a premium macOS daily driver.
- **Complexity (Low / Med / High)**: Implementation effort, code footprint, and maintenance overhead.
- **Break-Risk (Zero / Low / Med / High)**: Vulnerability to YouTube Music web app DOM/HTML redesigns.
- **Feasibility (Immediate / Near-Term / Advanced)**: Readiness for clean, error-free implementation in the existing codebase.

| Rank | Feature | Impact | Complexity | Break-Risk | Feasibility | Recommended Priority |
| :---: | :--- | :---: | :---: | :---: | :---: | :---: |
| **1** | **System Now Playing (`MPNowPlayingInfoCenter` & `MPRemoteCommandCenter`)** | **5/5** | Low | **Zero** | Immediate | **P0 (Must-Have)** |
| **2** | **Native macOS Application Menus & Standard Shortcuts (`NSApp.mainMenu`)** | **5/5** | Low | **Zero** | Immediate | **P0 (Must-Have)** |
| **3** | **Window Position/Size Persistence & Title Bar Polish** | **4.5/5** | Low | **Zero** | Immediate | **P0 (Must-Have)** |
| **4** | **Like / Thumbs Up Bridge & Controls (Popover, Hotkey, Remote)** | **4.5/5** | Low-Med | Low | Immediate | **P0 (Must-Have)** |
| **5** | **Rich macOS Notifications on Track Change (with Album Artwork)** | **4.5/5** | Low-Med | **Zero** | Immediate | **P1 (High)** |
| **6** | **Mini Player / Compact Floating "Always on Top" Mode** | **4.5/5** | Medium | **Zero** | Immediate | **P1 (High)** |
| **7** | **Notch-Adaptive Menu Bar Status Item Modes (Icon-Only vs Title)** | **4/5** | Low | **Zero** | Immediate | **P1 (High)** |
| **8** | **Shuffle & Repeat Playback Mode Controls & Sync** | **3.5/5** | Low-Med | Low | Immediate | **P1 (High)** |
| **9** | **Sleep Timer with Smooth Volume Fade-Out** | **3.5/5** | Low | **Zero** | Immediate | **P1 (High)** |
| **10** | **Expanded & Configurable Global Hotkeys (Like, Mini Player, App Toggle)** | **4/5** | Medium | **Zero** | Immediate | **P1 (High)** |
| **11** | **Refined Ad/Upsell Suppression CSS** | **3.5/5** | Low | Low | Immediate | **P1 (High)** |
| **12** | **Dock Icon Visibility Preference (Menu Bar Only vs Dock & App Switcher)** | **3.5/5** | Low | **Zero** | Immediate | **P2 (Medium)** |
| **13** | **Top Navigation Bar (Back/Forward/Reload buttons in window titlebar)** | **3/5** | Low-Med | **Zero** | Immediate | **P2 (Medium)** |
| **14** | **Native Lyrics Display** | **3/5** | Medium | Medium | Near-Term | **P2 (Medium)** |
| **15** | **Discord Rich Presence (RPC)** | **2.5/5** | Med-High | **Zero** | Advanced | **P3 (Nice-to-Have)** |

---

## 5. Technical Implementation Blueprints

### 5.1 System Now Playing (`NowPlayingManager.swift`)
```swift
import Foundation
import MediaPlayer
import AppKit

public final class NowPlayingManager {
    public static let shared = NowPlayingManager()
    private let infoCenter = MPNowPlayingInfoCenter.default()
    private let commandCenter = MPRemoteCommandCenter.shared()
    private var lastArtworkUrl: String = ""
    private var cachedArtwork: MPMediaItemArtwork?

    private init() {
        setupRemoteCommands()
    }

    public func update(with track: TrackState) {
        guard !track.title.isEmpty else {
            infoCenter.nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: track.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: track.isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0
        ]

        if track.artworkUrl == lastArtworkUrl, let artwork = cachedArtwork {
            info[MPMediaItemPropertyArtwork] = artwork
            self.infoCenter.nowPlayingInfo = info
        } else if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
            lastArtworkUrl = track.artworkUrl
            URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
                guard let self = self, let data = data, let image = NSImage(data: data) else { return }
                let artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
                self.cachedArtwork = artwork
                DispatchQueue.main.async {
                    var updated = self.infoCenter.nowPlayingInfo ?? [:]
                    updated[MPMediaItemPropertyArtwork] = artwork
                    self.infoCenter.nowPlayingInfo = updated
                }
            }.resume()
            self.infoCenter.nowPlayingInfo = info
        } else {
            self.infoCenter.nowPlayingInfo = info
        }
    }

    private func setupRemoteCommands() {
        commandCenter.playCommand.addTarget { _ in
            AppState.shared.play()
            return .success
        }
        commandCenter.pauseCommand.addTarget { _ in
            AppState.shared.pause()
            return .success
        }
        commandCenter.togglePlayPauseCommand.addTarget { _ in
            AppState.shared.togglePlay()
            return .success
        }
        commandCenter.nextTrackCommand.addTarget { _ in
            AppState.shared.next()
            return .success
        }
        commandCenter.previousTrackCommand.addTarget { _ in
            AppState.shared.previous()
            return .success
        }
        commandCenter.changePlaybackPositionCommand.addTarget { event in
            guard let posEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            AppState.shared.seek(to: posEvent.positionTime)
            return .success
        }
        commandCenter.likeCommand.addTarget { _ in
            AppState.shared.toggleLike()
            return .success
        }
    }
}
```

### 5.2 Rich macOS Notifications (`NotificationManager.swift`)
```swift
import Foundation
import UserNotifications
import AppKit

public final class NotificationManager {
    public static let shared = NotificationManager()
    private var lastNotifiedTrack: String = ""

    private init() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    public func notifyTrackChange(track: TrackState) {
        guard UserDefaults.standard.bool(forKey: "enableNotifications") else { return }
        guard !track.title.isEmpty else { return }
        let trackKey = "\(track.title)-\(track.artist)"
        guard trackKey != lastNotifiedTrack else { return }
        lastNotifiedTrack = trackKey

        let content = UNMutableNotificationContent()
        content.title = track.title
        content.subtitle = track.artist
        if !track.album.isEmpty {
            content.body = track.album
        }

        // Attach artwork if available
        if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
            URLSession.shared.downloadTask(with: url) { localURL, _, _ in
                guard let localURL = localURL else {
                    self.deliver(content: content)
                    return
                }
                let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
                let tempDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(UUID().uuidString)
                try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
                let targetURL = tempDir.appendingPathComponent("artwork.\(ext)")
                try? FileManager.default.copyItem(at: localURL, to: targetURL)

                if let attachment = try? UNNotificationAttachment(identifier: "artwork", url: targetURL, options: nil) {
                    content.attachments = [attachment]
                }
                self.deliver(content: content)
            }.resume()
        } else {
            deliver(content: content)
        }
    }

    private func deliver(content: UNMutableNotificationContent) {
        let request = UNNotificationRequest(identifier: "track_change", content: content, trigger: nil)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ["track_change"])
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
```

### 5.3 Mini Player Window Controller (`MiniPlayerWindowController.swift`)
```swift
import SwiftUI
import AppKit

public final class MiniPlayerWindowController: NSWindowController {
    public static let shared = MiniPlayerWindowController()

    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 200, y: 200, width: 320, height: 110),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.level = .floating
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.setFrameAutosaveName("YTMMiniPlayerWindow")
        window.contentView = NSHostingView(rootView: MiniPlayerView(appState: AppState.shared))
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func toggle() {
        guard let window = self.window else { return }
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
```

### 5.4 Native Menu Bar Setup (`MenuManager.swift`)
```swift
import AppKit

public final class MenuManager {
    public static func setupMenu() {
        let mainMenu = NSMenu()

        // 1. App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "YouTube Music")
        appMenu.addItem(withTitle: "About YouTube Music", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Preferences…", action: #selector(openPreferences), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide YouTube Music", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h").keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit YouTube Music", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // 2. File Menu
        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        fileMenu.addItem(withTitle: "Close Window", action: #selector(closeWindow), keyEquivalent: "w")
        fileMenu.addItem(withTitle: "Mini Player", action: #selector(toggleMiniPlayer), keyEquivalent: "m").keyEquivalentModifierMask = [.command, .shift]
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        // 3. Edit Menu (vital for WKWebView text input)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: Selector(("cut:")), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: Selector(("copy:")), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: Selector(("paste:")), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: Selector(("selectAll:")), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // 4. Playback Menu
        let playbackMenuItem = NSMenuItem()
        let playbackMenu = NSMenu(title: "Playback")
        playbackMenu.addItem(withTitle: "Play / Pause", action: #selector(togglePlay), keyEquivalent: " ")
        playbackMenu.addItem(withTitle: "Next Track", action: #selector(nextTrack), keyEquivalent: "\u{F703}") // Right arrow
        playbackMenu.addItem(withTitle: "Previous Track", action: #selector(prevTrack), keyEquivalent: "\u{F702}") // Left arrow
        playbackMenu.addItem(.separator())
        playbackMenu.addItem(withTitle: "Like Track", action: #selector(likeTrack), keyEquivalent: "l")
        playbackMenu.addItem(withTitle: "Toggle Shuffle", action: #selector(toggleShuffle), keyEquivalent: "s")
        playbackMenu.addItem(withTitle: "Toggle Repeat", action: #selector(toggleRepeat), keyEquivalent: "t")
        playbackMenuItem.submenu = playbackMenu
        mainMenu.addItem(playbackMenuItem)

        // 5. View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")
        viewMenu.addItem(withTitle: "Reload Page", action: #selector(reloadPage), keyEquivalent: "r")
        viewMenu.addItem(withTitle: "Actual Size", action: #selector(resetZoom), keyEquivalent: "0")
        viewMenu.addItem(withTitle: "Zoom In", action: #selector(zoomIn), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "Zoom Out", action: #selector(zoomOut), keyEquivalent: "-")
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // 6. Window Menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.miniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.zoom(_:)), keyEquivalent: "")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private static func closeWindow() { WebViewManager.shared.hidePlayerWindow() }
    @objc private static func toggleMiniPlayer() { MiniPlayerWindowController.shared.toggle() }
    @objc private static func togglePlay() { AppState.shared.togglePlay() }
    @objc private static func nextTrack() { AppState.shared.next() }
    @objc private static func prevTrack() { AppState.shared.previous() }
    @objc private static func likeTrack() { AppState.shared.toggleLike() }
    @objc private static func toggleShuffle() { AppState.shared.toggleShuffle() }
    @objc private static func toggleRepeat() { AppState.shared.toggleRepeat() }
    @objc private static func reloadPage() { WebViewManager.shared.webView?.reload() }
    @objc private static func resetZoom() { WebViewManager.shared.webView?.pageZoom = 1.0 }
    @objc private static func zoomIn() { WebViewManager.shared.webView?.pageZoom += 0.1 }
    @objc private static func zoomOut() { WebViewManager.shared.webView?.pageZoom -= 0.1 }
    @objc private static func openPreferences() { AppState.shared.showPreferences() }
}
```

---

## 6. Caveats

1. **YouTube Music DOM Mutability**: While `navigator.mediaSession` metadata and the HTML5 `<video>` element provide rock-solid playback state observation, UI control elements such as the like button (`ytmusic-like-button-renderer`) and shuffle/repeat buttons rely on YouTube Music's web component selectors. Selector fallbacks should always be included.
2. **Audio Capture / Equalizer Limitation**: WKWebView does not expose a public DSP tap into system audio output without using custom audio driver extensions or virtual audio devices (e.g. BlackHole/CoreAudio HAL plug-in). Building a native custom hardware EQ inside the app would require audio interception which adds high complexity. High-quality audio selection is best handled via YouTube Music's native audio settings stream selection.
3. **App Sandbox & WebSocket**: The WebSocket server on `127.0.0.1:49152` requires `com.apple.security.network.server` and `client` entitlements, which are already present in `YouTubeMusicNative.entitlements`. System Now Playing (`MediaPlayer`) and notifications (`UserNotifications`) require no special sandbox entitlements on macOS.

---

## 7. Conclusion & Recommended Roadmap

The current application already provides a clean WKWebView wrapper with a responsive menu bar popover and sub-10ms WebSocket bridge. However, to transform it into a true **personal daily driver** that rivals Apple Music or Spotify desktop, the following execution plan is recommended:

### Milestone 1: Core System & Desktop Integration (P0 — Highest Impact)
1. **System Now Playing**: Implement `NowPlayingManager` with `MPNowPlayingInfoCenter` (artwork, title, artist, live scrubber) and `MPRemoteCommandCenter` (system media keys, headphones, lock screen).
2. **Native Application Menus**: Install complete `NSApp.mainMenu` with App, File, Edit (clipboard/undo), Playback, View, and Window menus to support all standard macOS keyboard shortcuts (`Cmd+W`, `Cmd+Q`, `Cmd+R`, `Cmd+V`, `Space`).
3. **Window Geometry & Traffic Light Polish**: Set `frameAutosaveName` on `NSWindow` to preserve size/position; polish top window chrome.
4. **Like / Thumbs Up Sync**: Add `likeStatus` to `TrackState` and wire `toggleLike()` into native Swift controls and global hotkeys (`⌥ ⌘ L`).

### Milestone 2: Desktop Multitasking & Ambient UX (P1)
1. **Rich Track Change Notifications**: Implement `NotificationManager` using `UserNotifications` with high-resolution artwork attachment and user toggle.
2. **Mini Player / Floating "Always on Top" Mode**: Implement `MiniPlayerWindowController` and SwiftUI `MiniPlayerView` (~300x105 pt) with hover controls.
3. **Menu Bar Customization**: Allow user selection between "Icon only", "Icon + Title", or "Marquee" to prevent notch crowding.
4. **Sleep Timer**: Add countdown timer with smooth volume fade-out.
5. **Configurable Global Hotkeys**: Add hotkey configuration in preferences.

### Milestone 3: Advanced Polish (P2 / P3)
1. **Navigation Toolbar**: Add subtle back/forward navigation buttons to the main window title bar.
2. **Dock Visibility Setting**: Allow user to choose "Show in Dock" vs "Menu Bar Only".
3. **Discord Rich Presence**: Optional RPC module for gaming/developer status sharing.

---

## 8. Verification Method

To verify these findings and any subsequent feature implementations:

1. **Clean Xcode Compilation**:
   ```bash
   xcodebuild -project YouTubeMusicNative.xcodeproj -scheme YouTubeMusicNative -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO
   ```
2. **Codebase Inspection**:
   - Inspect `YouTubeMusicNative/App/WebViewManager.swift:172-188` to verify window autosave absence.
   - Inspect `YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift:64-77` to verify hardcoded Carbon keycodes.
   - Inspect absence of `MediaPlayer` and `UserNotifications` frameworks via `grep_search`.
3. **Manual Functional Smoke Test (post-implementation)**:
   - Play a song on YouTube Music.
   - Check macOS Control Center -> "Now Playing" -> Verify YouTube Music tile displays title, artist, duration, live scrubber, and cover art.
   - Lock screen (or sleep display) -> Verify lock screen shows player widget and scrubber.
   - Press keyboard Play/Pause key (F8) -> Verify playback toggles without app having focus.
   - Trigger track change -> Verify banner notification appears with artwork thumbnail.
   - Press `⌥ ⌘ M` -> Verify compact Mini Player appears floating on top.
   - Press `Cmd+W` -> Verify full player window closes to menu bar while music continues playing.
