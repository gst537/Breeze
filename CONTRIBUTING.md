# Contributing to Breeze

Thank you for your interest in contributing to Breeze! We are building a native, high-performance macOS music player for YouTube Music focused on quiet luxury, audiophile acoustics, and native platform craftsmanship.

---

## ⚡ Quick Start

### Prerequisites
- **macOS 15.0 (Sequoia)** or later
- **Apple Silicon (M1/M2/M3/M4)** or Intel (universal binary supported)
- **Xcode 16.0+** with Command Line Tools (`xcode-select --install`)
- **Swift 6** toolchain

### Building & Running Locally
Clone the repository:
```bash
git clone https://github.com/gst537/YT_music.git
cd YT_music
```

Build and launch the release app:
```bash
./Scripts/install_app.sh
```

Run test suite:
```bash
swift test --no-parallel --skip BreezeUITests
```

---

## 🎨 Design & Craft Principles

Before opening a pull request, please keep our core tenets in mind:
1. **Quiet Luxury**: No garish purple gradients, neon borders, or aggressive glowing elements. Use subtle surface steps and 1px hairline borders (`Color.white.opacity(0.08)`).
2. **Zero Slop**: No speculative AI badges, emojis in section titles, or broken mock sheets. Every feature shipped must be fully functional and deliberate.
3. **True Native Performance**: Every view should render smoothly at 120Hz ProMotion with low CPU and battery footprint. Audio streams reliably via isolated WebKit processes with pure SwiftUI chrome.

---

## 🔄 Pull Request Workflow

1. **Fork & Branch**: Create a feature branch with a descriptive name (`git checkout -b feat/my-improvement`).
2. **Lint & Format**: Ensure code adheres to `.swiftformat` rules.
3. **Commit Messages**: Follow standard conventional commits:
   - `feat(...)`: New user-facing feature
   - `fix(...)`: Bug fix
   - `perf(...)`: Performance optimization
   - `refactor(...)`: Internal code improvement
4. **Submit PR**: Open a pull request against `main`. Provide a clear description and screenshots/GIFs for any visual changes.

---

## ⏱️ Maintainer Commitment (24h SLA)

We value your time and enthusiasm. As maintainers, we commit to:
- Acknowledging and triaging every opened issue within **24 hours**.
- Providing thorough, actionable feedback on pull requests within **48 hours**.
- Fostering an inclusive, welcoming community in GitHub Discussions.

