import SwiftUI

public struct InPageSearchView: View {
    @ObservedObject var viewModel: SearchViewModel = .shared
    @ObservedObject var appState: AppState = .shared
    @ObservedObject var quickSearchManager: QuickSearchManager = .shared
    @FocusState private var isSearchFieldFocused: Bool

    @State private var hoveredResultId: String? = nil
    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init() {}

    public var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 22) {
                // 1. Search Bar Header & Filter Pills
                searchBarHeaderSection

                // 2. Main Content Canvas
                if viewModel.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    emptySearchLandingView
                } else if viewModel.isSearching {
                    loadingShimmerSection
                } else {
                    searchResultsSection
                }

                Spacer().frame(height: 100) // Clearance for floating player bar
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
        }
        .background(Color.clear)
        .onAppear {
            isSearchFieldFocused = true
        }
    }

    // MARK: - 1. Search Bar Header & Scope Bar
    private var searchBarHeaderSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Search")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.white)

            // Frosted Search Input Field
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(viewModel.query.isEmpty ? .secondary : crimson)

                TextField("Search songs, albums, artists, or playlists… (↩ to search)", text: $viewModel.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
                    .focused($isSearchFieldFocused)
                    .onSubmit {
                        viewModel.executeSearch()
                    }

                if !viewModel.query.isEmpty {
                    Button(action: {
                        viewModel.clearSearch()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }

                Text("⌘F")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.4))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.08)))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(.ultraThinMaterial)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
            )

            // Live Autocomplete Suggestions Flyout
            if !viewModel.suggestions.isEmpty && !viewModel.query.isEmpty && !viewModel.isSearching {
                autocompleteSuggestionsFlyout
            }

            // Scope Filter Tabs
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SearchScope.allCases) { scope in
                        let isSelected = viewModel.selectedScope == scope
                        Button(action: {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                viewModel.selectedScope = scope
                                if !viewModel.query.isEmpty {
                                    viewModel.executeSearch()
                                }
                            }
                        }) {
                            Text(scope.rawValue)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundColor(isSelected ? .black : .white.opacity(0.85))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(isSelected ? Color.white : Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Autocomplete Flyout
    private var autocompleteSuggestionsFlyout: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(viewModel.suggestions.prefix(6)), id: \.self) { suggestion in
                Button(action: {
                    viewModel.selectSuggestion(suggestion)
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                        Text(suggestion)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                        Spacer()
                        Image(systemName: "arrow.up.left")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(red: 0.12, green: 0.12, blue: 0.16).opacity(0.95))
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.4), radius: 12, x: 0, y: 6)
    }

    // MARK: - 2. Empty State (Recents + Pinned + Browse Categories)
    private var emptySearchLandingView: some View {
        VStack(alignment: .leading, spacing: 28) {
            // Recent Searches
            if !viewModel.recentSearches.isEmpty {
                recentSearchesSection
            }

            // Pinned Shortcuts
            pinnedShortcutsSection

            // Browse Categories
            browseCategoriesGrid
        }
    }

    private var recentSearchesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("RECENT SEARCHES")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Spacer()
                Button("Clear") {
                    QuickSearchManager.shared.clearAllRecents()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.recentSearches, id: \.self) { query in
                        HStack(spacing: 6) {
                            Button(action: {
                                viewModel.selectSuggestion(query)
                            }) {
                                HStack(spacing: 5) {
                                    Image(systemName: "clock.arrow.circlepath")
                                        .font(.system(size: 11))
                                        .foregroundColor(crimson)
                                    Text(query)
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundColor(.white)
                                }
                            }
                            .buttonStyle(.plain)

                            Button(action: {
                                QuickSearchManager.shared.removeRecentSearch(query)
                            }) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                }
            }
        }
    }

    private var pinnedShortcutsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("PINNED SHORTCUTS")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.5))

            let bookmarks = displayedBookmarks
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(bookmarks) { pin in
                    Button(action: {
                        viewModel.selectSuggestion(pin.query)
                    }) {
                        HStack(spacing: 10) {
                            Image(systemName: pin.icon)
                                .font(.system(size: 14))
                                .foregroundColor(crimson)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pin.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                                Text(pin.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var displayedBookmarks: [QuickBookmark] {
        if !viewModel.pinnedBookmarks.isEmpty {
            return viewModel.pinnedBookmarks
        }
        return [
            QuickBookmark(title: "Top 50 Global Hits", subtitle: "Chart toppers & viral trends", icon: "chart.bar.fill", query: "Top 50 Global Hits"),
            QuickBookmark(title: "Deep Focus Lo-Fi", subtitle: "Beats to study & code to", icon: "headphones", query: "Lo-Fi Beats"),
            QuickBookmark(title: "Workout Power Hour", subtitle: "High tempo energy", icon: "bolt.heart.fill", query: "Workout Energy"),
            QuickBookmark(title: "Acoustic Chill", subtitle: "Laid-back acoustic sessions", icon: "guitars.fill", query: "Acoustic Chill")
        ]
    }

    private var browseCategoriesGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("BROWSE CATEGORIES")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.5))

            let categories: [(String, String, [Color])] = [
                ("Charts & Hits", "flame.fill", [Color(red: 0.95, green: 0.35, blue: 0.15), Color(red: 0.85, green: 0.10, blue: 0.20)]),
                ("Chill & Lo-Fi", "moon.stars.fill", [Color(red: 0.55, green: 0.25, blue: 0.85), Color(red: 0.25, green: 0.35, blue: 0.85)]),
                ("Workout & Energy", "bolt.fill", [Color(red: 0.90, green: 0.15, blue: 0.30), Color(red: 0.95, green: 0.40, blue: 0.60)]),
                ("Focus & Study", "brain.head.profile", [Color(red: 0.10, green: 0.60, blue: 0.65), Color(red: 0.15, green: 0.75, blue: 0.85)]),
                ("Rock & Metal", "guitars.fill", [Color(red: 0.30, green: 0.30, blue: 0.35), Color(red: 0.10, green: 0.10, blue: 0.12)]),
                ("Party & Dance", "sparkles", [Color(red: 0.95, green: 0.65, blue: 0.15), Color(red: 0.95, green: 0.35, blue: 0.25)])
            ]

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(categories, id: \.0) { title, icon, colors in
                    Button(action: {
                        viewModel.selectSuggestion(title)
                    }) {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(title)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            Spacer()
                            Image(systemName: icon)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(14)
                        .frame(height: 72)
                        .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - 3. Search Results Section
    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 28) {
            if viewModel.selectedScope == .all {
                // Top Result + Songs Side-by-Side
                HStack(alignment: .top, spacing: 24) {
                    if let top = viewModel.topResult {
                        topResultCard(top)
                            .frame(width: 320)
                    }

                    if !viewModel.songs.isEmpty {
                        songsListSection(tracks: Array(viewModel.songs.prefix(5)), showHeader: true)
                            .frame(maxWidth: .infinity)
                    }
                }

                // Albums Carousel
                if !viewModel.albums.isEmpty {
                    albumsCarouselSection
                }

                // Artists Carousel
                if !viewModel.artists.isEmpty {
                    artistsCarouselSection
                }

                // Playlists Carousel
                if !viewModel.playlists.isEmpty {
                    playlistsCarouselSection
                }
            } else if viewModel.selectedScope == .songs {
                songsListSection(tracks: viewModel.songs, showHeader: false)
            } else if viewModel.selectedScope == .albums {
                albumsGridSection
            } else if viewModel.selectedScope == .artists {
                artistsGridSection
            } else if viewModel.selectedScope == .playlists {
                playlistsGridSection
            }
        }
    }

    // MARK: - Top Result Hero Card
    private func topResultCard(_ item: SearchViewModel.SearchResultItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("TOP RESULT")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            Button(action: {
                if let vid = item.videoId, !vid.isEmpty {
                    PlayerService.shared.playTrack(
                        videoId: vid,
                        title: item.title,
                        artist: item.subtitle,
                        artworkUrl: item.artworkUrl,
                        queue: viewModel.songs
                    )
                } else {
                    viewModel.selectSuggestion(item.title)
                }
            }) {
                VStack(alignment: .leading, spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        if let url = URL(string: item.artworkUrl), !item.artworkUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                if let img = phase.image {
                                    img.resizable().aspectRatio(contentMode: .fill)
                                } else {
                                    Color.white.opacity(0.08)
                                }
                            }
                        } else {
                            Color.white.opacity(0.08)
                        }

                        // Hero Play Button
                        ZStack {
                            Circle().fill(Color.white).frame(width: 44, height: 44)
                                .shadow(color: Color.black.opacity(0.35), radius: 6, x: 0, y: 3)
                            Image(systemName: "play.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                                .offset(x: 1.5)
                        }
                        .padding(12)
                    }
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(item.type.rawValue.uppercased())
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(crimson)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(crimson.opacity(0.18)))

                            Text(item.subtitle)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.bottom, 6)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Songs List
    private func songsListSection(tracks: [CatalogTrack], showHeader: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if showHeader {
                Text("SONGS")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white.opacity(0.6))
            }

            VStack(spacing: 4) {
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    songResultRow(track: track, index: index)
                }
            }
        }
    }

    private func songResultRow(track: CatalogTrack, index: Int) -> some View {
        let isHovered = hoveredResultId == track.id
        return HStack(spacing: 12) {
            // Track Index
            Text("\(index + 1)")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(.white.opacity(0.4))
                .frame(width: 20, alignment: .trailing)

            // Mini Cover
            if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 40, height: 40)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(track.artist)
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer()

            if !track.album.isEmpty {
                Text(track.album)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.45))
                    .lineLimit(1)
                    .frame(maxWidth: 160, alignment: .leading)
            }

            Text(track.duration)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))

            Button(action: {
                PlayerService.shared.playTrack(track, queue: viewModel.songs)
            }) {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(isHovered ? crimson : .white.opacity(0.4))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovered ? Color.white.opacity(0.08) : Color.clear)
        )
        .contentShape(Rectangle())
        .onHover { hovered in hoveredResultId = hovered ? track.id : nil }
        .onTapGesture {
            PlayerService.shared.playTrack(track, queue: viewModel.songs)
        }
    }

    // MARK: - Albums Carousel & Grid
    private var albumsCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ALBUMS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.albums) { album in
                        albumCard(album)
                    }
                }
            }
        }
    }

    private var albumsGridSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
            ForEach(viewModel.albums) { album in
                albumCard(album)
            }
        }
    }

    private func albumCard(_ card: CatalogCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 150, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 150, height: 150)
            }

            Text(card.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            Text(card.subtitle)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(1)
        }
        .frame(width: 150)
        .contentShape(Rectangle())
        .onTapGesture {
            if !card.videoId.isEmpty {
                PlayerService.shared.loadAndPlay(videoId: card.videoId)
            } else {
                viewModel.selectSuggestion(card.title)
            }
        }
    }

    // MARK: - Artists Carousel & Grid
    private var artistsCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ARTISTS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(viewModel.artists) { artist in
                        artistCircle(artist)
                    }
                }
            }
        }
    }

    private var artistsGridSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 16)], spacing: 16) {
            ForEach(viewModel.artists) { artist in
                artistCircle(artist)
            }
        }
    }

    private func artistCircle(_ card: CatalogCard) -> some View {
        VStack(spacing: 8) {
            if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 120, height: 120)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 120, height: 120)
            }

            Text(card.title)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)

            Text("Artist")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(width: 120)
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.selectSuggestion(card.title)
        }
    }

    // MARK: - Playlists Carousel & Grid
    private var playlistsCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("PLAYLISTS")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.6))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.playlists) { playlist in
                        playlistCard(playlist)
                    }
                }
            }
        }
    }

    private var playlistsGridSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 16)], spacing: 16) {
            ForEach(viewModel.playlists) { playlist in
                playlistCard(playlist)
            }
        }
    }

    private func playlistCard(_ card: CatalogCard) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                AsyncImage(url: url) { phase in
                    if let img = phase.image {
                        img.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.white.opacity(0.08)
                    }
                }
                .frame(width: 150, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 150, height: 150)
            }

            Text(card.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            Text(card.subtitle.isEmpty ? "Playlist" : card.subtitle)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.6))
                .lineLimit(1)
        }
        .frame(width: 150)
        .contentShape(Rectangle())
        .onTapGesture {
            if !card.videoId.isEmpty {
                PlayerService.shared.loadAndPlay(videoId: card.videoId)
            } else {
                viewModel.selectSuggestion(card.title)
            }
        }
    }

    // MARK: - Loading Indicator
    private var loadingShimmerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .scaleEffect(0.85)
                Text("Searching YouTube Music...")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.top, 40)
    }
}
