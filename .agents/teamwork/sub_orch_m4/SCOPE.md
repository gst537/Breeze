# Scope: Milestone 4 - NotchKit-Grade Dynamic Island Overhaul (R4)

## Architecture
- `NotchShape.swift`:
  - Mathematical cubic Bézier curves ($\kappa \approx 0.55228$).
  - Attached mode: Concave upper shoulders ($R_s \approx 8–10\text{pt}$) matching physical MacBook screen bezel, flush at top.
  - Detached mode: Floats below notch/menubar with $\ge 6.0\text{pt}$ clearance, upper shoulders morph to convex corners ($R_b \approx 14–24\text{pt}$).
  - Conforms to `Shape` and `Animatable` (animatable data for radii and attachment state).
- `DynamicIslandView.swift` & `AtollDynamicIslandView.swift`:
  - Liquid glass backdrop: Multi-layer `.ultraThinMaterial` + dark obsidian gradient (`#14141A` to `#08080A`).
  - Specular rim stroke: Translucent white gradient stroke border (`lineWidth: 0.75`).
  - Ambient artwork glow: Live blurred underlayer with dynamic track artwork.
  - Real-time mini-EQ waveform: 4-bar sinusoidal harmonic animation ($0, 1.4, 2.8, 4.2$ phase offsets) in compact and expanded states.
  - Fluid spring animations (`response: 0.36, dampingFraction: 0.78`).
- `DynamicIslandWindowController.swift`:
  - Panel window level set to `.mainMenu + 1` (`NSWindow.Level(Int(CGWindowLevelForKey(.mainMenuWindow)) + 1)`).
  - Robust multi-monitor tracking prioritizing hardware notch display (`screen.auxiliaryTopLeftArea != nil`).
  - Hardware clearance assertion invariant ($\ge 6.0\text{pt}$ clearance in medium/expanded detached modes).

## Code Layout Ownership
- `YouTubeMusicNative/DynamicIsland/NotchShape.swift`
- `YouTubeMusicNative/DynamicIsland/DynamicIslandView.swift`
- `YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift`
- `YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift`
