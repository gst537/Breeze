import SwiftUI
import AppKit

public struct ExtendedNowPlayingStageView: View {
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared
    @ObservedObject private var lyricsManager = LyricsManager.shared
    @ObservedObject private var catalog = CatalogService.shared

    let onDismiss: () -> Void

    @State private var selectedTab: ExtendedTab = .upNext
    @State private var isScrubbing: Bool = false
    @State private var scrubTime: TimeInterval = 0.0
    @State private var pendingSeekTime: TimeInterval? = nil
    @State private var isVideoMode: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public enum ExtendedTab: String, CaseIterable, Identifiable {
        case upNext = "UP NEXT"
        case lyrics = "LYRICS"
        case related = "RELATED"

        public var id: String { rawValue }
    }

    public init(appState: AppState = .shared, onDismiss: @escaping () -> Void = {}) {
        self.appState = appState
        self.onDismiss = onDismiss
    }

    public var body: some View {
        ZStack {
            // Background Layer: Aurora Mesh + Frosted Acrylic
            FluidAuroraMeshView(isPlaying: appState.currentTrack.isPlaying)
                .ignoresSafeArea()

            Color.black.opacity(0.68)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top Header Bar
                headerBar
                    .padding(.horizontal, 32)
                    .padding(.top, 18)
                    .padding(.bottom, 12)

                // Main 2-Column Split Content
                HStack(alignment: .top, spacing: 48) {
                    // Left Column: Artwork, Info & Controls
                    leftPlayerColumn
                        .frame(maxWidth: 460)

                    Divider()
                        .background(Color.white.opacity(0.1))

                    // Right Column: Up Next Queue & Lyrics Tabs
                    rightContentColumn
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.05, green: 0.05, blue: 0.07))
        .onAppear {
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            lyricsManager.updateCurrentTime(appState.currentTrack.currentTime)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
        .onReceive(appState.$currentTrack) { track in
            lyricsManager.updateCurrentTime(track.currentTime)
        }
        .onChangeCompat(of: appState.currentTrack.title) { _, _ in
            pendingSeekTime = nil
            lyricsManager.fetchLyrics(for: appState.currentTrack)
            if !appState.currentTrack.artworkUrl.isEmpty {
                colorExtractor.extractPalette(from: appState.currentTrack.artworkUrl)
            }
        }
    }

    // MARK: - 1. Top Header Bar
    private var headerBar: some View {
        HStack {
            Button(action: onDismiss) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .bold))
                    Text("Done")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.85))
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.white.opacity(0.1)))
            }
            .buttonStyle(.plain)
            .help("Minimize Player (ESC)")

            Spacer()

            VStack(spacing: 2) {
                Text("NOW PLAYING")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
                    .tracking(1.5)

                Text(appState.currentTrack.album.isEmpty ? "YouTube Music" : appState.currentTrack.album)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                    .lineLimit(1)
            }

            Spacer()

            // Output AirPlay icon
            HStack(spacing: 6) {
                Image(systemName: "airplayaudio")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
            .frame(width: 60, alignment: .trailing)
        }
    }

    // MARK: - 2. Left Column (Artwork, Scrubber & Controls)
    private var leftPlayerColumn: some View {
        VStack(spacing: 16) {
            Spacer()

            // Song / Video Interactive Mode Switcher (Kaset Style)
            HStack(spacing: 4) {
                Button(action: {
                    HapticsManager.shared.buttonClick()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        isVideoMode = false
                    }
                }) {
                    Text("Song")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isVideoMode ? .white.opacity(0.55) : .white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(!isVideoMode ? Color.white.opacity(0.20) : Color.clear)
                        )
                }
                .buttonStyle(.plain)

                Button(action: {
                    HapticsManager.shared.buttonClick()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                        isVideoMode = true
                    }
                }) {
                    Text("Video")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(isVideoMode ? .white : .white.opacity(0.55))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(isVideoMode ? Color.white.opacity(0.20) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(2)
            .background(Capsule().fill(Color.white.opacity(0.08)))

            if !isVideoMode {
                // Large 1:1 Glowing Square Artwork (Song Mode)
                ZStack {
                    // Dynamic ambient color glow
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(colorExtractor.primaryColor.opacity(0.45))
                        .blur(radius: 36)
                        .frame(width: 320, height: 320)

                    Group {
                        if let url = URL(string: appState.currentTrack.artworkUrl), !appState.currentTrack.artworkUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                case .empty, .failure:
                                    defaultArtworkPlaceholder
                                @unknown default:
                                    defaultArtworkPlaceholder
                                }
                            }
                        } else {
                            defaultArtworkPlaceholder
                        }
                    }
                    .frame(width: 340, height: 340)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.5)
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 24, x: 0, y: 12)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                // 16:9 Video Canvas Container with PiP (Video Mode)
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.black)
                        .frame(width: 380, height: 214)

                    // Video canvas
                    WebViewRepresentable(webView: WebViewManager.shared.webView, isVisible: true)
                        .frame(width: 380, height: 214)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Picture-in-Picture Button Overlay
                    Button(action: {
                        HapticsManager.shared.buttonClick()
                        WebViewManager.shared.togglePictureInPicture()
                    }) {
                        HStack(spacing: 5) {
                            Image(systemName: "pip.enter")
                                .font(.system(size: 11, weight: .bold))
                            Text("PiP")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.70))
                                .background(.ultraThinMaterial, in: Capsule())
                        )
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 0.5))
                    }
                    .buttonStyle(.plain)
                    .padding(12)
                    .help("Toggle Picture-in-Picture")
                }
                .frame(width: 380, height: 214)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8)
                )
                .shadow(color: colorExtractor.primaryColor.opacity(0.35), radius: 20, x: 0, y: 8)
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            // Track & Artist Metadata
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(appState.currentTrack.title.isEmpty ? "Not Playing" : appState.currentTrack.title)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(appState.currentTrack.artist.isEmpty ? "YouTube Music" : appState.currentTrack.artist)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer()

                Button(action: {
                    appState.toggleLike()
                }) {
                    Image(systemName: appState.currentTrack.likeStatus == "LIKE" ? "heart.fill" : "heart")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(appState.currentTrack.likeStatus == "LIKE" ? crimson : .white.opacity(0.6))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)

            // Timeline Scrubber
            VStack(spacing: 6) {
                let displayTime: TimeInterval = {
                    if isScrubbing {
                        return scrubTime
                    }
                    if let pending = pendingSeekTime {
                        if abs(appState.currentTrack.currentTime - pending) <= 1.0 {
                            DispatchQueue.main.async {
                                pendingSeekTime = nil
                            }
                            return appState.currentTrack.currentTime
                        }
                        return pending
                    }
                    return appState.currentTrack.currentTime
                }()
                let duration = max(appState.currentTrack.duration, 1.0)
                let progress = min(max(displayTime / duration, 0.0), 1.0)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                            .frame(height: 5)

                        Capsule()
                            .fill(LinearGradient(colors: [crimson, Color(red: 1.0, green: 0.4, blue: 0.5)], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(progress), height: 5)

                        Circle()
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)
                            .offset(x: max(0, min(geo.size.width * CGFloat(progress) - 7, geo.size.width - 14)))
                    }
                    .frame(height: 14)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { val in
                                isScrubbing = true
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                scrubTime = Double(ratio) * duration
                            }
                            .onEnded { val in
                                let ratio = max(0, min(val.location.x / geo.size.width, 1.0))
                                let target = Double(ratio) * duration
                                scrubTime = target
                                pendingSeekTime = target
                                appState.seek(to: target)
                                isScrubbing = false

                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                    if pendingSeekTime == target {
                                        pendingSeekTime = nil
                                    }
                                }
                            }
                    )
                }
                .frame(height: 14)

                HStack {
                    Text(formatTime(displayTime))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.55))

                    Spacer()

                    let remaining = duration - displayTime
                    Text("-" + formatTime(remaining))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.55))
                }
            }
            .padding(.horizontal, 8)

            // Main Playback Controls
            HStack(spacing: 36) {
                // Shuffle
                Button(action: {
                    HapticsManager.shared.buttonClick()
                    appState.toggleShuffle()
                }) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(appState.currentTrack.isShuffled ? crimson : .white.opacity(0.55))
                }
                .buttonStyle(.plain)

                // Previous
                Button(action: {
                    HapticsManager.shared.trackSkip()
                    appState.previous()
                }) {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                }
                .buttonStyle(.plain)

                // Play / Pause Circle
                Button(action: {
                    HapticsManager.shared.playPause()
                    appState.togglePlay()
                }) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 58, height: 58)
                            .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 4)

                        Image(systemName: appState.currentTrack.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(Color(red: 0.08, green: 0.08, blue: 0.1))
                            .offset(x: appState.currentTrack.isPlaying ? 0 : 2)
                    }
                }
                .buttonStyle(.plain)

                // Next
                Button(action: {
                    HapticsManager.shared.trackSkip()
                    appState.next()
                }) {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(.white)
                }
                .buttonStyle(.plain)

                // Repeat
                Button(action: {
                    HapticsManager.shared.buttonClick()
                    appState.toggleRepeat()
                }) {
                    Image(systemName: appState.currentTrack.repeatMode == "ONE" ? "repeat.1" : "repeat")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(appState.currentTrack.repeatMode != "NONE" ? crimson : .white.opacity(0.55))
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 4)

            // Volume Slider
            HStack(spacing: 12) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.45))

                Slider(value: Binding(
                    get: { appState.currentTrack.volume },
                    set: { appState.setVolume($0) }
                ), in: 0.0...1.0)
                .accentColor(Color.white.opacity(0.85))

                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.45))
            }
            .frame(width: 260)
            .padding(.top, 4)

            Spacer()
        }
    }

    // MARK: - 3. Right Column (Tabs: UP NEXT vs LYRICS)
    private var rightContentColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Segmented Tab Picker (UP NEXT | LYRICS)
            HStack(spacing: 12) {
                ForEach(ExtendedTab.allCases) { tab in
                    let isSelected = selectedTab == tab
                    Button(action: {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            selectedTab = tab
                        }
                    }) {
                        Text(tab.rawValue)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.5))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(isSelected ? Color.white.opacity(0.18) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.top, 8)

            // Tab Content
            if selectedTab == .upNext {
                queueListView
            } else if selectedTab == .lyrics {
                lyricsScrollView
            } else if selectedTab == .related {
                relatedListView
            }
        }
    }

    // MARK: - 4. Up Next Queue View
    private var queueListView: some View {
        let queue = !appState.queueTracks.isEmpty ? appState.queueTracks : catalog.trendingTracks
        let mixTitle = appState.currentTrack.title.isEmpty ? "Current track" : appState.currentTrack.title
        let filterChips = ["All", "Familiar", "Popular", "Discover", "Deep cuts", "Party", "2010s"]

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                // Mix Banner & Save Button (Matching Image 5)
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Playing from")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundColor(.white.opacity(0.45))
                        Text("\(mixTitle) mix")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white.opacity(0.9))
                    }

                    Spacer()

                    Button(action: {}) {
                        HStack(spacing: 4) {
                            Image(systemName: "bookmark")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Save")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.trailing, 8)

                // Quick Filter Chips (Matching Image 5)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(filterChips, id: \.self) { chip in
                            let isAll = chip == "All"
                            Text(chip)
                                .font(.system(size: 12, weight: isAll ? .semibold : .medium))
                                .foregroundColor(isAll ? .black : .white.opacity(0.85))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(isAll ? Color.white : Color.white.opacity(0.1)))
                        }
                    }
                    .padding(.vertical, 2)
                }

                Divider().background(Color.white.opacity(0.08))

                // Track List
                ForEach(Array(queue.enumerated()), id: \.element.id) { index, track in
                    let isCurrent = track.title == appState.currentTrack.title
                    Button(action: {
                        catalog.playTrack(track)
                    }) {
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(isCurrent ? crimson : .white.opacity(0.35))
                                .frame(width: 22)

                            // Track thumbnail
                            Group {
                                if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                                    AsyncImage(url: url) { phase in
                                        if let img = phase.image {
                                            img.resizable().aspectRatio(contentMode: .fill).frame(width: 38, height: 38).clipped()
                                        } else {
                                            Color.white.opacity(0.08)
                                        }
                                    }
                                } else {
                                    Color.white.opacity(0.08)
                                }
                            }
                            .frame(width: 38, height: 38)
                            .clipShape(RoundedRectangle(cornerRadius: 6))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(track.title)
                                    .font(.system(size: 13, weight: isCurrent ? .bold : .medium))
                                    .foregroundColor(isCurrent ? crimson : .white)
                                    .lineLimit(1)

                                Text(track.artist)
                                    .font(.system(size: 11.5))
                                    .foregroundColor(.white.opacity(0.55))
                                    .lineLimit(1)
                            }

                            Spacer()

                            Text(track.duration)
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.white.opacity(0.4))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isCurrent ? Color.white.opacity(0.1) : Color.white.opacity(0.02))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.trailing, 12)
        }
    }

    // MARK: - 4b. Related Content View
    private var relatedListView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Recommended for You")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))

                ForEach(catalog.trendingTracks) { track in
                    Button(action: {
                        catalog.playTrack(track)
                    }) {
                        HStack(spacing: 12) {
                            if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                                AsyncImage(url: url) { phase in
                                    if let img = phase.image {
                                        img.resizable().aspectRatio(contentMode: .fill).frame(width: 44, height: 44).clipped()
                                    } else {
                                        Color.white.opacity(0.08)
                                    }
                                }
                                .frame(width: 44, height: 44)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(track.title)
                                    .font(.system(size: 13.5, weight: .medium))
                                    .foregroundColor(.white)
                                    .lineLimit(1)

                                Text(track.artist)
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.6))
                                    .lineLimit(1)
                            }

                            Spacer()

                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 20))
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.03)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.trailing, 12)
        }
    }

    // MARK: - 5. Lyrics View (Synced + Plain Fallback)
    private var lyricsScrollView: some View {
        Group {
            if lyricsManager.isLoading && lyricsManager.lines.isEmpty && lyricsManager.rawPlainText.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Fetching lyrics…")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !lyricsManager.lines.isEmpty {
                syncedLyricsScrollView
            } else if !lyricsManager.rawPlainText.isEmpty {
                plainLyricsScrollView
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Text("No lyrics available for this song.")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white.opacity(0.45))
                }
                .padding(.top, 40)
            }
        }
    }

    private var syncedLyricsScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    ForEach(Array(lyricsManager.lines.enumerated()), id: \.element.id) { index, line in
                        let isActive = (lyricsManager.activeLineIndex == index)
                        Text(line.text.isEmpty ? "♪" : line.text)
                            .font(.system(size: isActive ? 24 : 19, weight: isActive ? .bold : .medium, design: .rounded))
                            .foregroundColor(isActive ? .white : .white.opacity(0.35))
                            .blur(radius: isActive ? 0 : 0.4)
                            .scaleEffect(isActive ? 1.02 : 0.98, anchor: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                appState.seek(to: line.startTime)
                            }
                            .id(line.id)
                            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isActive)
                    }
                }
                .padding(.vertical, 24)
            }
            .onChangeCompat(of: lyricsManager.activeLineIndex) { _, newIndex in
                guard let idx = newIndex, idx >= 0, idx < lyricsManager.lines.count else { return }
                let lineId = lyricsManager.lines[idx].id
                withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
                    proxy.scrollTo(lineId, anchor: .center)
                }
            }
        }
    }

    private var plainLyricsScrollView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("PLAIN LYRICS")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.45))
                        .tracking(1.5)
                    Spacer()
                }
                .padding(.bottom, 4)

                Text(lyricsManager.rawPlainText)
                    .font(.system(size: 17, weight: .regular, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineSpacing(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 24)
            .padding(.trailing, 16)
        }
    }

    private var defaultArtworkPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "music.note")
                .font(.system(size: 64))
                .foregroundColor(.white.opacity(0.4))
        }
        .frame(width: 340, height: 340)
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard !seconds.isNaN, !seconds.isInfinite, seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
