# Dynamic Island Technical Survey & Architectural Audit Handoff Report

**Target Subsystem**: YouTube Music macOS Dynamic Island & Notch Hardware Integration  
**Files Audited**:
- `YouTubeMusicNative/DynamicIsland/NotchGeometry.swift`
- `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift`
- `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift`
- `YouTubeMusicNative/DynamicIsland/DynamicIslandView.swift`
- `YouTubeMusicNative/App/AppState.swift`
- `YouTubeMusicNative/Views/ScrubberView.swift`
- `YouTubeMusicNative/Views/ArtworkImageView.swift`
- `YouTubeMusicNative/Views/AppleMusicTopBarView.swift`
- `YouTubeMusicNative/Views/AppleMusicPlayerBarView.swift`
- `YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift`
- `YouTubeMusicNative/Views/MainWindowView.swift`
- `Tests/run_all_tests.sh`

---

## 1. Observation

### Obs 1: Non-Notch Display Presentation Defect (160pt Blank Notch Void)
- **File**: `YouTubeMusicNative/DynamicIsland/NotchGeometry.swift:54-63`
  ```swift
  } else {
      // Screen without physical notch (External displays / older Macs)
      self.hasPhysicalNotch = false
      let nWidth = 180.0
      let nHeight = 32.0
      self.notchWidth = nWidth
      self.notchHeight = nHeight
      self.notchX = frame.midX - (nWidth / 2.0)
      self.notchY = frame.maxY - nHeight
  }
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/NotchGeometry.swift:14-17`
  ```swift
  public var collapsedWidth: CGFloat {
      // Wings on both sides of the notch (each wing ~90pt)
      notchWidth + 180.0
  }
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:76-79`
  ```swift
  // Center: Black Hardware Notch Spacer
  Spacer()
      .frame(width: max(geometry.notchWidth - 20.0, 120.0))
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:154-164`
  ```swift
  let view = AtollDynamicIslandView(
      appState: AppState.shared,
      geometry: notchGeometry,
      isExpanded: isExpanded,
      onToggleExpand: { [weak self] in ... }
  )
  panel.contentView = NSHostingView(rootView: view)
  ```
- **Direct Output on Test Machine**:
  A test script querying `NSScreen.screens` showed:
  - Screen 0 (Internal MacBook Pro 14" Liquid Retina XDR): `frame=(0.0, 0.0, 1512.0, 982.0)`, `auxiliaryTopLeftArea=(0.0, 950.0, 663.5, 32.0)`, `auxiliaryTopRightArea=(848.5, 950.0, 663.5, 32.0)`.
  - Screen 1 (External 1080p Monitor): `frame=(1512.0, -98.0, 1920.0, 1080.0)`, `auxiliaryTopLeftArea=nil`, `auxiliaryTopRightArea=nil`.
  When rendered on Screen 1 or any non-notch display, `NotchGeometry` sets `hasPhysicalNotch = false`, yet assigns `notchWidth = 180.0` and `collapsedWidth = 360.0`. `AtollDynamicIslandView` creates a 160.0pt empty spacer in the middle of a 360pt wide black bar. On an external monitor without a camera housing, the user sees a disconnected bar with a giant 160pt empty black gap in the center.

### Obs 2: Hardware Notch Occlusion in Expanded Mode
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:176-179`
  ```swift
  if isExpanded {
      // Center expanded card below the notch
      targetX = notchGeometry.notchX + (notchGeometry.notchWidth / 2.0) - (targetWidth / 2.0)
      targetY = screen.frame.maxY - targetHeight - 4.0
  }
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:105-126, 214-215`
  ```swift
  // Header: Glowing High-Res Art + Metadata + Like
  HStack(spacing: 12) {
      miniArtworkThumbnail(size: 52)
      VStack(alignment: .leading, spacing: 3) {
          Text(...) // Title
          Text(...) // Artist
      }
      Spacer()
      // Like Button
  }
  ...
  .padding(.horizontal, 16)
  .padding(.vertical, 14)
  .frame(width: geometry.expandedWidth, height: geometry.expandedHeight)
  ```
- **Geometry Calculation**:
  - `screen.frame.maxY` = 982.0 pt.
  - Physical notch height = 32.0 pt (extends from `Y = 950.0` to `Y = 982.0`).
  - `targetHeight` = 150.0 pt.
  - `targetY = 982.0 - 150.0 - 4.0 = 828.0 pt`.
  - Top of window panel: `targetY + targetHeight = 828.0 + 150.0 = 978.0 pt`.
  - The physical notch is located between `Y = 950.0` and `Y = 982.0`.
  - The top 28 points of the window panel (`Y = 950.0` to `Y = 978.0`) sit underneath the physical black camera housing.
  - Inside `expandedAtollCard`, top padding is 14 points, so the header row containing the 52pt artwork, track title, and artist name begins at `Y = 978.0 - 14.0 = 964.0 pt`.
  - `Y = 964.0 pt` is 14 points inside the physical hardware notch housing. The artwork top and track title are directly blocked by the black glass and aluminum chassis of the physical Mac notch.

### Obs 3: View Destruction on Every State Transition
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
      let view = AtollDynamicIslandView(...)
      panel.contentView = NSHostingView(rootView: view)
  }
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:58`
  ```swift
  .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isExpanded)
  ```
- **Result**:
  Every time `setExpanded` is triggered (on hover or click), `panel.contentView` is overwritten with a newly allocated `NSHostingView(rootView: view)`. The prior SwiftUI hierarchy is torn down, all `@State` properties (`isScrubbing`, `scrubTime`) are reset, any in-flight SwiftUI `.spring` or `.transition` animations are aborted, and the view instantly pops into the new size without spring interpolation.

### Obs 4: Hover Thrashing / Jitter (Zero Debounce & Grace Period)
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
- **Result**:
  - `mouseEntered` calls `setExpanded(true)`. The window animates its frame downward by 122 points and expands horizontally.
  - While the window frame is animating via `NSAnimationContext`, the cursor may momentarily be outside the interpolated frame, triggering `mouseExited`.
  - `mouseExited` calls `setExpanded(false)` instantly with zero delay.
  - The window jumps back upward, placing the cursor inside again, which re-triggers `mouseEntered`.
  - This induces rapid expand-retract flickering (hover jitter).
  - Furthermore, moving the cursor 1px off the window border instantly slams the island shut while the user attempts to click scrubber or transport controls.

### Obs 5: Missing Medium State
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:11`
  ```swift
  public private(set) var isExpanded: Bool = false
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:9`
  ```swift
  let isExpanded: Bool
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandView.swift:8`
  ```swift
  var isExpanded: Bool
  ```
- **Result**:
  State is modeled purely as a binary `Bool` (`isExpanded: false` or `true`). The requirement specifies: *"Hover and click expansions transition smoothly with spring animations between compact, medium, and expanded states without visual clipping or jitter."* There is no intermediate medium state for quick playback glance / minimal transport.

### Obs 6: Infinite Auto-Show Playback Loop Preventing User Dismissal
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
- **Result**:
  During playback, `AppState.shared.currentTrack` updates every second as `currentTime` increments. If the user explicitly hides the island via hotkey (`⌥⌘I`), top bar button, or `controller.hide()`, `isVisible` becomes `false`. On the next 1-second track tick, `$currentTrack` fires, sees `track.isPlaying == true` and `!self.isVisible == true`, and forcibly calls `self.show()`. The user cannot dismiss the island while music is playing.

### Obs 7: Window Shadow Hard Clipping at Frame Boundaries
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:140`
  ```swift
  p.hasShadow = false
  ```
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:57`
  ```swift
  .shadow(color: Color.black.opacity(isExpanded ? 0.6 : 0.0), radius: isExpanded ? 24 : 0, x: 0, y: isExpanded ? 10 : 0)
  ```
- **Result**:
  The NSPanel size is set to the exact dimension of the card (e.g., 380 x 150 pt). The SwiftUI view applies a blur shadow with radius 24pt and vertical offset 10pt. In macOS AppKit, an `NSWindow` does not render pixels outside its `contentRect`. Because `p.hasShadow = false`, the 24pt soft shadow is abruptly clipped at the edge of the window frame, resulting in sharp, ugly square boundaries around a rounded card.

### Obs 8: DynamicIslandWindowController Not Conforming to ObservableObject
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:5, 10-11`
  ```swift
  public final class DynamicIslandWindowController: NSObject, NSWindowDelegate {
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
- **Result**:
  `DynamicIslandWindowController` does not conform to `ObservableObject`, nor are `isVisible` and `isExpanded` annotated with `@Published`. When `toggle()` or `show()` or `hide()` executes, SwiftUI views that read `DynamicIslandWindowController.shared.isVisible` do not receive invalidation notifications and fail to re-render, leaving the toggle icon visually out of sync with the true window visibility.

### Obs 9: Missing Screen Configuration Change Observers
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift:16-33`
- **Result**:
  The controller registers observers for `NSWindow.willEnterFullScreenNotification` and `NSWindow.didExitFullScreenNotification`, but completely omits `NSApplication.didChangeScreenParametersNotification`. When an external monitor is plugged/unplugged, the MacBook lid is closed (clamshell mode), or screen resolution changes, `notchGeometry` retains stale frame coordinates, leading to off-screen panels or mispositioned wings.

### Obs 10: Code Duplication of Scrubber and Artwork Views
- **File**: `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift:227-278, 281-309`
- **File**: `YouTubeMusicNative/DynamicIsland/DynamicIslandView.swift:112-163, 201-230`
- **File**: `YouTubeMusicNative/Views/ScrubberView.swift:1-116`
- **File**: `YouTubeMusicNative/Views/ArtworkImageView.swift:1-104`
- **Result**:
  Both Dynamic Island views re-implement ad-hoc scrubbing math, time formatting, and thumbnail image downloading with placeholder fallbacks, bypassing the tested, polished, specular-glow-styled `ScrubberView` and `ArtworkImageView` components.

---

## 2. Logic Chain

1. **Premise 1 (Notch vs Non-Notch Presentation)**:
   - Modern macOS devices span two primary display environments: (a) MacBook displays with a camera housing (`auxiliaryTopLeftArea != nil`), and (b) external monitors / older Macs without a camera housing (`auxiliaryTopLeftArea == nil`).
   - `AtollDynamicIslandView` was built assuming a physical camera housing is always present, inserting a `Spacer` with width `max(geometry.notchWidth - 20.0, 120.0)` (Obs 1).
   - In non-notch environments, `NotchGeometry` falls back to `notchWidth = 180.0`, creating a 160pt void (Obs 1).
   - Therefore, on non-notch displays, the island presents as two disconnected islands separated by an artificial black void, violating Requirement R1.2 (Clean, centered compact pill presentation on non-notch external or built-in displays).

2. **Premise 2 (Geometry Math for Expanded State)**:
   - On a hardware notch screen, the display bezel extends from the physical top down to `screen.frame.maxY - notchHeight` (Obs 1, Obs 2).
   - Any pixel rendered between `Y = screen.frame.maxY - notchHeight` and `Y = screen.frame.maxY` is hidden behind the physical black glass and aluminum of the notch (Obs 2).
   - Setting `targetY = screen.frame.maxY - targetHeight - 4.0` places the top of the expanded card at `Y = screen.frame.maxY - 4.0` (Obs 2).
   - Because `notchHeight >= 32.0`, the top 28pt of the card is occluded. The header row containing artwork, title, and artist is positioned at `Y = screen.frame.maxY - 18.0`, rendering it behind the physical camera (Obs 2).
   - Therefore, the current expanded card positioning math produces a severe hardware occlusion bug on notch-equipped MacBooks.

3. **Premise 3 (Animation Lifecycle and View Identity)**:
   - SwiftUI relies on persistent view identities across state mutations to interpolate animations using `.spring()` and transitions (Obs 3).
   - Reassigning `panel.contentView = NSHostingView(rootView: view)` on every state change destroys the view identity and reinstantiates the view from scratch (Obs 3).
   - Therefore, the spring animation declared in `AtollDynamicIslandView.swift:58` never executes during window expansion or retraction; the content redraws abruptly.

4. **Premise 4 (Hover Hysteresis & Event Loop)**:
   - When a mouse enters a window, if that window expands downwards and moves its origin, the cursor position relative to the window frame shifts (Obs 4).
   - Without an exit grace period or debounce timer, momentary cursor excursions during frame interpolation immediately trigger `mouseExited` (Obs 4).
   - `mouseExited` immediately collapses the window, putting the cursor back inside, creating an infinite hover thrashing cycle (Obs 4).

5. **Premise 5 (State Synchronization and Auto-Show)**:
   - `AppState.shared.$currentTrack` emits on every playback second because `currentTime` changes continuously (Obs 6).
   - The sink closure checks `if track.isPlaying && !self.isVisible` and calls `self.show()` without checking whether the user deliberately hid the island (Obs 6).
   - Therefore, user actions to toggle or hide the island are overridden within 1000ms by the playback clock, making the hide feature inoperable during active playback.

---

## 3. Caveats

1. **Hardware Notch Physical Bezel Variation**:
   - The physical camera housing dimensions vary slightly across models: MacBook Pro 14" (menu bar ~32pt, notch ~185pt wide), MacBook Pro 16" (menu bar ~37pt, notch ~195pt wide), and MacBook Air M2/M3 (menu bar ~32pt, notch ~175pt wide).
   - `NotchGeometry` calculates width via `right.origin.x - (left.origin.x + left.size.width)`. On macOS 12+, this API accurately reflects the hardware safe margin. However, the calculation must strictly guard against negative or zero values if system menu bar status items crowd into the notch margins.
2. **Display Arrangement Edge Cases**:
   - In multi-display setups where a MacBook Pro (with notch) is arranged below or to the side of a non-notch primary display, `screen.frame.origin` is non-zero. The calculation in `NotchGeometry` currently relies on `left.origin.x + left.size.width`. Because `auxiliaryTopLeftArea` is in global screen coordinates, `left.origin.x` already contains `screen.frame.origin.x`. This was confirmed on the local test device.
3. **Milestone Test Expectations**:
   - `Milestone8AtollDynamicIslandTests.swift:57` asserts `fallback.collapsedWidth == 360.0` for `screen: nil`. Any refactor must ensure that `fallback.collapsedWidth` remains backward compatible with this assertion (or the test suite is updated in alignment with orchestrator requirements).

---

## 4. Conclusion

The Dynamic Island architecture has a strong visual foundation but suffers from 10 concrete engineering flaws that prevent it from meeting production standards:
1. **Non-notch displays** render an un-styled 160pt empty notch spacer because `AtollDynamicIslandView` does not branch on `hasPhysicalNotch`.
2. **Expanded mode on notch displays** places the top of the card at `screen.frame.maxY - 4.0`, burying the artwork and track title directly behind the opaque hardware camera housing.
3. **SwiftUI animations are broken** because `DynamicIslandWindowController.updateContent()` allocates a new `NSHostingView` on every toggle, destroying view identity and animation contexts.
4. **Hover interaction jitters violently** due to un-debounced tracking area callbacks and lack of an exit grace period.
5. **No medium state exists**, violating the 3-state requirement (compact, medium, expanded).
6. **Auto-show cannot be dismissed** because `$currentTrack` fires every second and unconditionally re-opens the window during active playback.
7. **Window shadows are clipped** because the panel has `hasShadow = false` and lacks padding around the 380x150 card.
8. **Top bar button tint does not update** because `DynamicIslandWindowController` does not conform to `ObservableObject`.
9. **Screen resolution and connection changes** are ignored due to missing `didChangeScreenParametersNotification` observation.
10. **Scrubber and artwork code is duplicated** instead of leveraging `ScrubberView` and `ArtworkImageView`.

---

## 5. Concrete Recommended Fix Strategies

### Fix Strategy 1: Smart Notch vs Non-Notch Adaptive Layout in `AtollDynamicIslandView`
Refactor the collapsed presentation to adaptively render based on `geometry.hasPhysicalNotch`:
- **If `geometry.hasPhysicalNotch == true`**:
  Render the dual-ear wings flanking the notch:
  - Left ear (mini artwork thumbnail + track title, width ~86pt)
  - Center notch spacer (`Spacer().frame(width: geometry.notchWidth)`)
  - Right ear (live neon EQ waveform + compact time, width ~86pt)
  - Total collapsed width: `geometry.notchWidth + 180.0`
- **If `geometry.hasPhysicalNotch == false`**:
  Render a sleek, continuous, centered compact pill:
  - Mini artwork thumbnail (22pt)
  - Track title & artist (marquee / lineLimit 1)
  - Live animated waveform + elapsed time
  - Width: ~210pt, Height: 32pt, CornerRadius: 16pt (capsule)
  - Floating 6pt below the menu bar or centered in the top screen margin.

### Fix Strategy 2: Correct Expanded Card Geometry Math in `DynamicIslandWindowController`
Fix line 179 of `DynamicIslandWindowController.swift`:
```swift
if isExpanded {
    targetX = notchGeometry.notchX + (notchGeometry.notchWidth / 2.0) - (targetWidth / 2.0)
    if notchGeometry.hasPhysicalNotch {
        // Position card cleanly below the physical hardware notch with 6pt margin
        targetY = (screen.frame.maxY - notchGeometry.notchHeight) - targetHeight - 6.0
    } else {
        // On non-notch displays, float below the menu bar
        targetY = screen.visibleFrame.maxY - targetHeight - 8.0
    }
}
```
This guarantees that 100% of the expanded card and its header row (artwork, title, artist, like button) sits in clear, visible display area, completely free from notch occlusion.

### Fix Strategy 3: Single Persistent NSHostingView & State-Driven Architecture
- Make `DynamicIslandWindowController: ObservableObject`.
- Expose `@Published public private(set) var isVisible: Bool = false`.
- Expose `@Published public private(set) var mode: IslandMode = .compact`.
- Define `public enum IslandMode: Equatable { case compact, medium, expanded }`.
- In `setupPanel()`, instantiate `NSHostingView` once:
  ```swift
  let rootView = AtollDynamicIslandView(controller: self, appState: AppState.shared)
  panel.contentView = NSHostingView(rootView: rootView)
  ```
- Mutate `self.mode = newMode`. The view updates reactively within the same hosting view, enabling smooth SwiftUI `.spring` transitions between states.

### Fix Strategy 4: Add Medium State (~320 x 58 pt)
Provide a 3-tier expansion ladder:
1. `.compact`: 32pt height. Glanceable status and waveform.
2. `.medium`: 58pt height, 320pt width. 38pt artwork, title, artist, and compact play/pause + skip next buttons. Ideal for hover preview.
3. `.expanded`: 150pt height, 380pt width. Full glowing art, scrubber with draggable thumb, like button, shuffle, prev, play/pause, next, repeat. Ideal for click / pinned interaction.

### Fix Strategy 5: Hover Hysteresis, Exit Grace Period & Click-to-Pin
- Add a 350ms exit grace timer:
  ```swift
  private var exitGraceTimer: Timer?

  @objc public func mouseEntered(with event: NSEvent) {
      exitGraceTimer?.invalidate()
      exitGraceTimer = nil
      if !isPinned && mode == .compact {
          setMode(.medium) // or .expanded based on preference
      }
  }

  @objc public func mouseExited(with event: NSEvent) {
      guard !isPinned else { return }
      exitGraceTimer?.invalidate()
      exitGraceTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
          self?.setMode(.compact)
      }
  }
  ```
- Clicking the island sets `isPinned = true`, locking it expanded until clicked again or user clicks outside.

### Fix Strategy 6: Respect User Dismissal in Auto-Show Playback Observer
- Introduce `private var userDismissed: Bool = false`.
- In `hide()` and `toggle()` (when hiding): `userDismissed = true`.
- In `show()` and `toggle()` (when showing): `userDismissed = false`.
- Add track transition detection to avoid firing on progress ticks:
  ```swift
  AppState.shared.$currentTrack
      .map { ($0.isPlaying, $0.videoId, $0.title) }
      .removeDuplicates { $0 == $1 }
      .receive(on: DispatchQueue.main)
      .sink { [weak self] isPlaying, videoId, title in
          guard let self = self else { return }
          if isPlaying && !self.userDismissed {
              if !self.isVisible && !self.isSuppressedByFullScreen {
                  self.show()
              }
          }
      }
      .store(in: &cancellables)
  ```

### Fix Strategy 7: Fix Window Shadow Clipping
- Enable `panel.hasShadow = true` on the NSPanel, or
- Add 20pt transparent insets inside the NSPanel frame so the SwiftUI shadow can spread softly without clipping against the window frame.

### Fix Strategy 8: Register for Screen Parameter Notifications
- In `DynamicIslandWindowController.init()`:
  ```swift
  NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleScreenParametersChanged),
      name: NSApplication.didChangeScreenParametersNotification,
      object: nil
  )
  ```
- In `handleScreenParametersChanged`:
  ```swift
  @objc private func handleScreenParametersChanged(_ notification: Notification) {
      notchGeometry = NotchGeometry(screen: NotchGeometry.notchScreen)
      if isVisible {
          updatePosition(animate: false)
      }
  }
  ```

---

## 6. Verification Method

1. **Automated Test Suite Verification**:
   Execute the full test runner to guarantee zero regressions across all 15 suites:
   ```bash
   cd /Users/tarungs/PERSONAL/Youtube_Music && ./Tests/run_all_tests.sh
   ```
   *Expected Result*: Exit code 0, "ALL TEST SUITES PASSED CLEANLY (15/15 GREEN)".

2. **Empirical Notch Geometry & Controller Verification**:
   Directly test `Milestone7AppleMusicAndDynamicIslandTests` and `Milestone8AtollDynamicIslandTests`:
   ```bash
   DERIVED_DATA=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug | head -n 1)
   DYLIB="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib"
   RPATH="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS"
   swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
     Tests/EmpiricalTests/Milestone8AtollDynamicIslandTests.swift -o /tmp/m8_atoll_island && /tmp/m8_atoll_island
   ```

3. **Visual Verification of Hardware Occlusion & Pill Presentation**:
   - Verify that on a notch display, `targetY + targetHeight <= screen.frame.maxY - notchHeight`, confirming that the entire expanded card sits below the physical notch bezel.
   - Verify that on a non-notch display (`hasPhysicalNotch == false`), the collapsed view renders as a single unified capsule without an empty center spacer.
   - Verify that hiding the island during playback does not cause the island to re-open on the next second tick.
   - Verify that hovering does not trigger rapid expand-retract flickering.

4. **Invalidation Conditions**:
   - If Apple removes or modifies `auxiliaryTopLeftArea` / `auxiliaryTopRightArea` in future macOS SDKs.
   - If tests fail with altered `collapsedWidth` constants without updating test assertion baselines.
