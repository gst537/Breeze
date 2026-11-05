# Dynamic Island Window Controller & AppKit Architecture Handoff Report

**Target Component**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift`  
**Milestone**: M1.1 — Dynamic Island Controller & AppKit Window Architecture  
**Author**: Explorer M1.1 (`teamwork_explorer_m1_1`)  
**Date**: 2026-11-04  

---

## 1. Observation

### Obs 1: Missing `ObservableObject` Conformance and Non-Reactive Visibility State
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:5-11`
  ```swift
  public final class DynamicIslandWindowController: NSObject, NSWindowDelegate {
      public static let shared = DynamicIslandWindowController()

      private var panel: NSPanel?
      private var trackingArea: NSTrackingArea?
      public private(set) var isVisible: Bool = false
      public private(set) var isExpanded: Bool = false
  ```
- **File**: `YouTubeMusicNative/Views/AppleMusicTopBarView.swift:312-316`
  ```swift
  Button(action: { DynamicIslandWindowController.shared.toggle() }) {
      Image(systemName: "capsule.portrait.fill")
          .font(.system(size: 12, weight: .medium))
          .foregroundColor(DynamicIslandWindowController.shared.isVisible ? crimson : .secondary)
  ```
- **Direct Finding**: `DynamicIslandWindowController` is an ordinary `NSObject` without `ObservableObject` conformance or `@Published` attributes. SwiftUI views like `AppleMusicTopBarView` read `DynamicIslandWindowController.shared.isVisible` directly without registering an `@ObservedObject` subscription. When the island is toggled, hidden, or shown, SwiftUI is not notified to invalidate or re-evaluate its body, leaving the top bar button color permanently stale.

### Obs 2: View Identity Destruction on State Mutations
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:120-124`
  ```swift
  public func setExpanded(_ expanded: Bool) {
      guard isExpanded != expanded else { return }
      isExpanded = expanded
      updatePosition(animate: true)
      updateContent()
  }
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:152-164`
  ```swift
  private func updateContent() {
      guard let panel = panel else { return }
      let view = AtollDynamicIslandView(
          appState: AppState.shared,
          geometry: notchGeometry,
          isExpanded: isExpanded,
          onToggleExpand: { [weak self] in
              guard let self = self else { return }
              self.setExpanded(!self.isExpanded)
          }
      )
      panel.contentView = NSHostingView(rootView: view)
  }
  ```
- **Direct Finding**: Calling `updateContent()` replaces `panel.contentView` with a newly constructed `NSHostingView(rootView: view)` on every single expand or retract. This destroys the entire existing SwiftUI view tree, discards all internal `@State` variables (`isScrubbing`, `scrubTime`), cancels active spring animations declared in `AtollDynamicIslandView.swift:58`, and forces an abrupt redraw rather than an interpolated transition.

### Obs 3: Lack of Hover Debounce / Grace Period Causing Rapid Jitter
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:217-224`
  ```swift
  // MARK: - Mouse Hover Interaction (Atoll Expand / Retract)
  @objc public func mouseEntered(with event: NSEvent) {
      setExpanded(true)
  }

  @objc public func mouseExited(with event: NSEvent) {
      setExpanded(false)
  }
  ```
- **Direct Finding**: As the window expands from 32pt height down to 150pt height via `NSAnimationContext`, cursor displacement during interpolation triggers instantaneous `mouseExited` events. Because there is zero debounce or exit grace timer, `mouseExited` immediately calls `setExpanded(false)`. The retracting panel then re-captures the cursor, triggering `mouseEntered` again in an infinite rapid jitter loop. Additionally, when clicking scrubber or playback controls, moving the cursor 1px beyond the window edge snaps the island shut without warning.

### Obs 4: Auto-Show Playback Loop Overriding Manual User Dismissal
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:61-72`
  ```swift
  // Auto-show Dynamic Island at hardware notch whenever music starts playing
  AppState.shared.$currentTrack
      .receive(on: DispatchQueue.main)
      .sink { [weak self] track in
          guard let self = self else { return }
          if track.isPlaying {
              if !self.isVisible && !self.isSuppressedByFullScreen && !AppState.shared.isFullscreenStagePresented && !AppState.shared.isExtendedPlayerPresented {
                  self.show()
              }
          }
      }
      .store(in: &cancellables)
  ```
- **Direct Finding**: `AppState.shared.$currentTrack` emits on every 1-second progress tick because `currentTime` increments continuously during active playback. When the user manually dismisses the island via `⌥⌘I`, the top bar button, or `hide()`, `self.isVisible` is set to `false`. Within 1000ms, the next progress tick invokes the sink closure, observes `track.isPlaying == true` and `!self.isVisible == true`, and forcibly calls `self.show()`. The user cannot dismiss the island during playback.

### Obs 5: Hard Window Shadow Clipping
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:140`
  ```swift
  p.hasShadow = false
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:57`
  ```swift
  .shadow(color: Color.black.opacity(isExpanded ? 0.6 : 0.0), radius: isExpanded ? 24 : 0, x: 0, y: isExpanded ? 10 : 0)
  ```
- **Direct Finding**: The `NSPanel` bounds are sized exactly to the card geometry (e.g. 380x150 pt). Because AppKit windows do not draw content outside their window frame and `p.hasShadow = false`, the 24pt blur shadow produced by SwiftUI is hard-clipped at the rectangle perimeter, creating visible jagged square cutoff lines around rounded corners.

### Obs 6: Missing Display Reconfiguration Observers
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:16-33`
- **Direct Finding**: The controller observes `NSWindow.willEnterFullScreenNotification` and `didExitFullScreenNotification`, but fails to register for `NSApplication.didChangeScreenParametersNotification`. Connecting an external display, disconnecting a monitor, toggling clamshell mode, or changing display scaling leaves `notchGeometry` referencing stale screen coordinates, causing the panel to float off-center or remain positioned off-screen.

### Obs 7: Test Suite Dependency Baseline
- **File**: `Tests/EmpiricalTests/Milestone7AppleMusicAndDynamicIslandTests.swift:101-120`
  ```swift
  let controller = DynamicIslandWindowController.shared
  assert(!controller.isVisible, "DynamicIsland is initially hidden")
  controller.show()
  assert(controller.isVisible, "DynamicIsland isVisible == true after show()")
  controller.setExpanded(true)
  assert(controller.isExpanded, "DynamicIsland isExpanded == true after setExpanded(true)")
  controller.setExpanded(false)
  assert(!controller.isExpanded, "DynamicIsland isExpanded == false after setExpanded(false)")
  controller.hide()
  assert(!controller.isVisible, "DynamicIsland isVisible == false after hide()")
  controller.toggle()
  assert(controller.isVisible, "DynamicIsland toggles to visible")
  controller.toggle()
  assert(!controller.isVisible, "DynamicIsland toggles back to hidden")
  ```
- **File**: `Tests/EmpiricalTests/Milestone8AtollDynamicIslandTests.swift:90-105`
  ```swift
  let controller = DynamicIslandWindowController.shared
  assert(!controller.isVisible, "Controller is initially hidden")
  controller.show()
  assert(controller.isVisible, "Controller isVisible == true after show()")
  assert(controller.notchGeometry.collapsedWidth >= 340.0, "Controller computed valid notch collapsed width")
  controller.setExpanded(true)
  assert(controller.isExpanded, "Controller isExpanded == true after expand")
  controller.setExpanded(false)
  assert(!controller.isExpanded, "Controller isExpanded == false after retract")
  controller.hide()
  assert(!controller.isVisible, "Controller isVisible == false after hide()")
  ```
- **Direct Finding**: Existing test suites assert `controller.isVisible`, `controller.isExpanded`, `controller.setExpanded(true/false)`, `controller.show()`, `controller.hide()`, and `controller.toggle()`. Refactoring the controller to support the 3-tier `IslandMode` (`.compact`, `.medium`, `.expanded`) must preserve these properties and methods without breaking test assertions.

---

## 2. Logic Chain

1. **State Reactivity**:
   - Conforming `DynamicIslandWindowController` to `ObservableObject` and publishing `isVisible`, `mode`, `isPinned`, and `notchGeometry` allows SwiftUI views (`AppleMusicTopBarView`, `MainWindowView`, `AtollDynamicIslandView`) to observe changes reactively via `@ObservedObject`.
   - Retaining `public var isExpanded: Bool { mode == .expanded }` and `public func setExpanded(_ expanded: Bool)` satisfies all existing test assertions in Milestone 7 and 8 (Obs 7) while adopting the richer 3-tier model.

2. **Persistent Hosting View**:
   - Rebuilding `NSHostingView` on every state change destroys the SwiftUI state graph (Obs 2).
   - By creating `NSHostingView` once in `setupPanel()` and updating `hostingView.rootView` (or allowing `AtollDynamicIslandView` to directly observe `controller`), view identity is preserved.
   - Preserving view identity enables SwiftUI's internal diffing engine to smoothly interpolate frame sizes and opacity using `.spring()` animations across `.compact`, `.medium`, and `.expanded` states.

3. **Hover Hysteresis & Pinning**:
   - Implementing an `exitGraceTimer: Timer?` with a 350ms duration ensures that transient cursor excursions during frame interpolation do not immediately slam the window shut (Obs 3).
   - Entering the view cancels the timer immediately.
   - An explicit `isPinned: Bool` state prevents hover retraction when the user clicks the island to interact with controls or scrubber.

4. **Auto-Show Loop Remediation**:
   - The Combine pipeline currently fires on every 1-second `currentTime` tick (Obs 4).
   - Using `.map { (isPlaying: $0.isPlaying, videoId: $0.videoId, title: $0.title) }` and `.removeDuplicates` strictly isolates actual track transitions from playback clock ticks.
   - Introducing `private var userDismissed: Bool = false` prevents the island from re-appearing after the user clicks hide/toggle on the current track.
   - When a genuinely new track begins (`videoId` or `title` changes), `userDismissed` resets to `false`, allowing the island to gracefully present the new track.

5. **Window Shadow**:
   - Setting `p.hasShadow = true` on the borderless `NSPanel` enables macOS WindowServer to compute and render the hardware drop shadow against the transparent non-opaque panel (Obs 5).
   - Calling `panel.invalidateShadow()` whenever the panel frame changes forces WindowServer to re-rasterize the shadow contour along the continuous rounded corners, eliminating square clipping.

6. **Display Parameters Observation**:
   - Registering for `NSApplication.didChangeScreenParametersNotification` ensures that whenever screens are attached, removed, or scaled, `NotchGeometry` is re-instantiated and the panel's coordinates and dimensions are updated immediately (Obs 6).

---

## 3. Caveats

1. **Multi-Display Arrangement**:
   `NotchGeometry.notchScreen` selects the screen with `auxiliaryTopLeftArea != nil`, falling back to `NSScreen.main`. In multi-monitor arrangements, if an external display is active, the notch screen remains the built-in laptop screen if present. When the laptop is in clamshell mode (lid closed), `auxiliaryTopLeftArea` becomes nil and `NSScreen.main` is the external monitor; the controller will automatically transition to the non-notch pill presentation.
2. **SwiftUI Spring Response vs AppKit Animation Duration**:
   AppKit's `NSAnimationContext` uses `CAMediaTimingFunction(name: .easeInEaseOut)` with `duration = 0.32`. SwiftUI views should align their spring parameters (`response: 0.32`, `dampingFraction: 0.82`) to guarantee synchronous resizing.
3. **Menu Bar Inset on Non-Notch Displays**:
   On non-notch displays, `screen.visibleFrame.maxY` already subtracts the height of the macOS system menu bar. Positioning the floating pill at `screen.visibleFrame.maxY - targetHeight - 4.0` keeps it cleanly below the menu bar without overlapping menu bar titles.

---

## 4. Conclusion

The redesigned `DynamicIslandWindowController` provides:
1. Complete `ObservableObject` conformance with `@Published` properties for `isVisible`, `mode`, `isPinned`, and `notchGeometry`.
2. 3-tier `IslandMode` (`.compact`, `.medium`, `.expanded`) with 100% backward compatibility for `.isExpanded` and `setExpanded(_:)`.
3. Persistent `NSHostingView` allocation in `setupPanel()` preserving SwiftUI view identity and spring animations.
4. 350ms hover exit grace timer and click-to-pin support.
5. Auto-show guard filtering out 1-second progress ticks and respecting `userDismissed`.
6. Native WindowServer shadow with `invalidateShadow()` preventing clipped boundaries.
7. `NSApplication.didChangeScreenParametersNotification` screen listener.

---

## 5. Ready-to-Implement Swift Code

### Primary File: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift`

```swift
import AppKit
import SwiftUI
import Combine

/// Expansion tiers for the Dynamic Island presentation
public enum IslandMode: Equatable {
    case compact
    case medium
    case expanded
}

public final class DynamicIslandWindowController: NSObject, ObservableObject, NSWindowDelegate {
    public static let shared = DynamicIslandWindowController()

    // MARK: - Published State
    @Published public private(set) var isVisible: Bool = false
    @Published public private(set) var mode: IslandMode = .compact
    @Published public private(set) var isPinned: Bool = false
    @Published public private(set) var notchGeometry: NotchGeometry = NotchGeometry()

    // Backward compatibility for existing empirical tests and external callers
    public var isExpanded: Bool {
        mode == .expanded
    }

    // MARK: - Private Properties
    private var panel: NSPanel?
    private var hostingView: NSHostingView<AtollDynamicIslandView>?
    private var trackingArea: NSTrackingArea?
    private var exitGraceTimer: Timer?
    private var userDismissed: Bool = false
    private var isSuppressedByFullScreen: Bool = false
    private var cancellables = Set<AnyCancellable>()
    private var lastTrackId: String = ""

    // MARK: - Lifecycle
    private override init() {
        super.init()
        registerObservers()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        exitGraceTimer?.invalidate()
    }

    // MARK: - Notification Observers
    private func registerObservers() {
        // Fullscreen space transitions
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowDidEnterFullScreen),
            name: NSWindow.willEnterFullScreenNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleWindowDidExitFullScreen),
            name: NSWindow.didExitFullScreenNotification,
            object: nil
        )

        // Screen configuration / hotplug / resolution changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        // Fullscreen Stage presentation
        AppState.shared.$isFullscreenStagePresented
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isFullscreen in
                guard let self = self else { return }
                if isFullscreen {
                    self.panel?.orderOut(nil)
                } else if self.isVisible && !self.isSuppressedByFullScreen {
                    self.updatePosition(animate: false)
                    self.panel?.orderFront(nil)
                }
            }
            .store(in: &cancellables)

        // Extended Player Stage presentation
        AppState.shared.$isExtendedPlayerPresented
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isExtended in
                guard let self = self else { return }
                if isExtended {
                    self.panel?.orderOut(nil)
                } else if self.isVisible && !self.isSuppressedByFullScreen && !AppState.shared.isFullscreenStagePresented {
                    self.updatePosition(animate: false)
                    self.panel?.orderFront(nil)
                }
            }
            .store(in: &cancellables)

        // Auto-show Dynamic Island at hardware notch on track transition or initial play start.
        // Filters out continuous 1-second progress ticks to avoid infinite auto-show loops.
        AppState.shared.$currentTrack
            .map { (isPlaying: $0.isPlaying, videoId: $0.videoId, title: $0.title) }
            .removeDuplicates { lhs, rhs in
                lhs.isPlaying == rhs.isPlaying && lhs.videoId == rhs.videoId && lhs.title == rhs.title
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] track in
                guard let self = self else { return }
                guard track.isPlaying else { return }

                let currentId = track.videoId.isEmpty ? track.title : track.videoId
                if !currentId.isEmpty && currentId != self.lastTrackId {
                    // Reset user dismissal flag when a new track starts playing
                    self.userDismissed = false
                    self.lastTrackId = currentId
                }

                if !self.userDismissed && !self.isVisible && !self.isSuppressedByFullScreen
                    && !AppState.shared.isFullscreenStagePresented
                    && !AppState.shared.isExtendedPlayerPresented {
                    self.show()
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Notification Handlers
    @objc private func handleScreenParametersChanged(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            guard let screen = NotchGeometry.notchScreen else { return }
            self.notchGeometry = NotchGeometry(screen: screen)
            if self.isVisible {
                self.updatePosition(animate: false)
                self.panel?.invalidateShadow()
            }
        }
    }

    @objc private func handleWindowDidEnterFullScreen(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isSuppressedByFullScreen = true
            self.panel?.orderOut(nil)
        }
    }

    @objc private func handleWindowDidExitFullScreen(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isSuppressedByFullScreen = false
            if self.isVisible {
                self.updatePosition(animate: false)
                self.panel?.orderFront(nil)
            }
        }
    }

    // MARK: - Public Window Controls
    public func show() {
        userDismissed = false
        notchGeometry = NotchGeometry(screen: NotchGeometry.notchScreen)
        if panel == nil {
            setupPanel()
        }

        updatePosition(animate: false)
        panel?.orderFront(nil)
        panel?.invalidateShadow()
        isVisible = true
    }

    public func hide() {
        exitGraceTimer?.invalidate()
        exitGraceTimer = nil
        userDismissed = true
        panel?.orderOut(nil)
        isVisible = false
        mode = .compact
        isPinned = false
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    // MARK: - Mode & Expansion Controls
    public func setMode(_ newMode: IslandMode, animate: Bool = true) {
        guard mode != newMode else { return }
        mode = newMode
        updatePosition(animate: animate)
        updateHostingView()

        if animate {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { [weak self] in
                self?.panel?.invalidateShadow()
            }
        } else {
            panel?.invalidateShadow()
        }
    }

    public func setExpanded(_ expanded: Bool, animate: Bool = true) {
        setMode(expanded ? .expanded : .compact, animate: animate)
    }

    public func toggleExpand() {
        setExpanded(!isExpanded)
    }

    public func togglePin() {
        isPinned.toggle()
        if isPinned {
            exitGraceTimer?.invalidate()
            exitGraceTimer = nil
            if mode == .compact {
                setMode(.expanded, animate: true)
            }
        }
    }

    public func setPinned(_ pinned: Bool) {
        isPinned = pinned
        if isPinned {
            exitGraceTimer?.invalidate()
            exitGraceTimer = nil
        }
    }

    // MARK: - AppKit Panel Setup
    private func setupPanel() {
        guard let screen = NotchGeometry.notchScreen else { return }
        notchGeometry = NotchGeometry(screen: screen)

        let initialFrame = targetFrame(for: mode, on: screen)

        let p = NSPanel(
            contentRect: initialFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.collectionBehavior = [.canJoinAllSpaces, .stationary]
        p.isMovableByWindowBackground = false
        p.delegate = self

        // Instantiate AtollDynamicIslandView once and maintain in persistent NSHostingView
        let rootView = AtollDynamicIslandView(
            appState: AppState.shared,
            geometry: notchGeometry,
            isExpanded: isExpanded,
            onToggleExpand: { [weak self] in
                self?.toggleExpand()
            }
        )
        let hosting = NSHostingView(rootView: rootView)
        hosting.frame = NSRect(origin: .zero, size: initialFrame.size)
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting

        self.panel = p
        self.hostingView = hosting

        setupTrackingArea()
    }

    private func updateHostingView() {
        guard let hosting = hostingView else { return }
        hosting.rootView = AtollDynamicIslandView(
            appState: AppState.shared,
            geometry: notchGeometry,
            isExpanded: isExpanded,
            onToggleExpand: { [weak self] in
                self?.toggleExpand()
            }
        )
    }

    // MARK: - Target Frame Calculation
    public func targetFrame(for targetMode: IslandMode, on screen: NSScreen) -> NSRect {
        let targetWidth: CGFloat
        let targetHeight: CGFloat

        switch targetMode {
        case .compact:
            if notchGeometry.hasPhysicalNotch {
                targetWidth = notchGeometry.collapsedWidth
                targetHeight = notchGeometry.collapsedHeight
            } else {
                targetWidth = 210.0
                targetHeight = 32.0
            }
        case .medium:
            targetWidth = 320.0
            targetHeight = 58.0
        case .expanded:
            targetWidth = notchGeometry.expandedWidth
            targetHeight = notchGeometry.expandedHeight
        }

        let targetX: CGFloat
        let targetY: CGFloat

        if targetMode == .compact {
            if notchGeometry.hasPhysicalNotch {
                // Anchored flush with top edge flanking the camera housing
                targetX = notchGeometry.notchX - ((targetWidth - notchGeometry.notchWidth) / 2.0)
                targetY = screen.frame.maxY - targetHeight
            } else {
                // Centered compact pill floating below menu bar
                targetX = screen.frame.midX - (targetWidth / 2.0)
                targetY = screen.visibleFrame.maxY - targetHeight - 4.0
            }
        } else {
            // Medium or Expanded: position cleanly below the notch or menu bar
            targetX = notchGeometry.notchX + (notchGeometry.notchWidth / 2.0) - (targetWidth / 2.0)
            if notchGeometry.hasPhysicalNotch {
                // Completely below physical camera bezel with 6pt safety margin
                targetY = (screen.frame.maxY - notchGeometry.notchHeight) - targetHeight - 6.0
            } else {
                // Floating below menu bar with 8pt margin
                targetY = screen.visibleFrame.maxY - targetHeight - 8.0
            }
        }

        return NSRect(x: targetX, y: targetY, width: targetWidth, height: targetHeight)
    }

    private func updatePosition(animate: Bool) {
        guard let screen = NotchGeometry.notchScreen, let panel = panel else { return }
        notchGeometry = NotchGeometry(screen: screen)

        let newFrame = targetFrame(for: mode, on: screen)

        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.32
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(newFrame, display: true)
            }
        } else {
            panel.setFrame(newFrame, display: true)
        }

        setupTrackingArea()
    }

    // MARK: - Tracking Area & Hover Interaction
    private func setupTrackingArea() {
        guard let contentView = panel?.contentView else { return }
        if let existing = trackingArea {
            contentView.removeTrackingArea(existing)
        }

        let area = NSTrackingArea(
            rect: contentView.bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        contentView.addTrackingArea(area)
        self.trackingArea = area
    }

    @objc public func mouseEntered(with event: NSEvent) {
        exitGraceTimer?.invalidate()
        exitGraceTimer = nil

        guard !isPinned else { return }
        if mode == .compact {
            setMode(.medium, animate: true)
        }
    }

    @objc public func mouseExited(with event: NSEvent) {
        guard !isPinned else { return }

        exitGraceTimer?.invalidate()
        exitGraceTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self = self, !self.isPinned else { return }
            self.setMode(.compact, animate: true)
        }
    }
}
```

---

### Supporting File: `YouTubeMusicNative/Views/AppleMusicTopBarView.swift`

Add `@ObservedObject` property wrapper to reactively observe the controller's visibility changes:

```swift
// Line 7:
@ObservedObject private var islandController = DynamicIslandWindowController.shared

// Line 312-316:
Button(action: { islandController.toggle() }) {
    Image(systemName: "capsule.portrait.fill")
        .font(.system(size: 12, weight: .medium))
        .foregroundColor(islandController.isVisible ? crimson : .secondary)
        .padding(5)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.07)))
}
```

---

## 6. Verification Method

1. **Automated Test Suite Verification**:
   Execute the full consolidated test runner to ensure 100% clean passes (15/15 green):
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music && ./Tests/run_all_tests.sh
   ```
   *Expected Result*: All 15 suites compile and pass with exit code 0.

2. **Empirical Controller Tests Execution**:
   Run Milestone 7 and Milestone 8 empirical test binaries:
   ```bash
   DERIVED_DATA=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug | head -n 1)
   DYLIB="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib"
   RPATH="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS"
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
     Tests/EmpiricalTests/Milestone8AtollDynamicIslandTests.swift -o /tmp/m8_atoll_island && /tmp/m8_atoll_island
   ```
   *Expected Result*: All assertions pass, confirming:
   - Initial hidden state: `!controller.isVisible`
   - Show state: `controller.isVisible == true`
   - Notch geometry: `controller.notchGeometry.collapsedWidth >= 340.0`
   - Expand state: `controller.isExpanded == true`
   - Retract state: `!controller.isExpanded`
   - Hide state: `!controller.isVisible`

3. **Behavioral Invalidation Checks**:
   - Verify that hiding the island during playback does NOT cause the window to re-appear within 1 second.
   - Verify that hover entry/exit does not trigger infinite jitter.
   - Verify that display screen parameter changes properly trigger `#selector(handleScreenParametersChanged)`.
