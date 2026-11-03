# Native macOS Web Wrapper & Dynamic Island Invariants

1. **Edge-to-Edge Web Canvas**: Never stack a native horizontal top bar over a web-based client that already possesses its own navigation and search headers. Use injected CSS to hide promotional clutter and offset the header for traffic lights (`padding-left: 76px`).
2. **Atoll Dynamic Island Model**: For macOS Dynamic Island features, anchor directly to the physical hardware notch via `NSScreen.auxiliaryTopLeftArea` and `auxiliaryTopRightArea`. Display collapsed wings flanking the camera notch and expand downwards with spring physics.
