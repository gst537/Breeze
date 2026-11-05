import SwiftUI

public struct NativeCatalogView: View {
    @ObservedObject var catalog = CatalogService.shared
    @ObservedObject var appState: AppState
    @ObservedObject private var colorExtractor = ColorExtractor.shared
    @ObservedObject private var auth = AuthManager.shared

    @State private var hoveredCardId: String? = nil
    @State private var hoveredTrackId: String? = nil
    @State private var shelfScrollPositions: [String: Int] = [:]

    // MARK: - Dynamic User Profile Name
    private var userProfileName: String {
        let name = auth.userDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if auth.isSignedIn && !name.isEmpty {
            return name.uppercased()
        } else if !name.isEmpty {
            return name.uppercased()
        } else {
            return "YOUR LIBRARY"
        }
    }

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 28) {
                // MARK: - Header & Dynamic Mood Pills
                headerSection

                // MARK: - Active Shelves (Based on Selected Section)
                if catalog.activeSection == .home {
                    homeContent
                } else if catalog.activeSection == .explore {
                    exploreContent
                } else if catalog.activeSection == .liked || catalog.activeSection == .library {
                    likedContent
                }

                // Space for floating player bar
                Spacer()
                    .frame(height: 90)
            }
            .padding(.horizontal, 28)
            .padding(.top, 24)
        }
        .background(Color.clear)
    }

    // MARK: - 1. Header Section
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(catalog.activeSection.rawValue)
                .font(.system(size: 28, weight: .bold, design: .default))
                .foregroundColor(.white)

            // Category Filter Pills (Apple Music Style)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(catalog.filterOptions, id: \.self) { filter in
                        let isSelected = catalog.selectedFilter == filter
                        Button(action: {
                            catalog.selectedFilter = filter
                        }) {
                            Text(filter)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .medium))
                                .foregroundColor(isSelected ? .black : .white.opacity(0.85))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? Color.white : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - 2. Home Content
    private var homeContent: some View {
        VStack(alignment: .leading, spacing: 32) {
            // Shelves of Cards (Quick Picks & Today's Hits)
            ForEach(catalog.homeShelves) { shelf in
                shelfSection(shelf: shelf)
            }

            // Top Songs Table
            songsTableSection(title: "Most Played This Week", tracks: catalog.trendingTracks)
        }
    }

    // MARK: - 3. Explore Content
    private var exploreContent: some View {
        VStack(alignment: .leading, spacing: 32) {
            ForEach(catalog.exploreShelves) { shelf in
                shelfSection(shelf: shelf)
            }
            songsTableSection(title: "Global Viral Hits", tracks: catalog.trendingTracks.reversed())
        }
    }

    // MARK: - 4. Liked Content
    private var likedContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Your Saved Songs & Favorites")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white.opacity(0.6))

            songsTableSection(title: "Favorite Tracks", tracks: catalog.likedTracks + catalog.trendingTracks.prefix(3))
        }
    }

    // MARK: - Shelf Builder with ScrollViewReader and Chevron Navigation
    private func shelfSection(shelf: CatalogShelf) -> some View {
        ScrollViewReader { proxy in
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .bottom) {
                    if shelf.title == "Listen again" {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(LinearGradient(
                                        colors: [Color(red: 0.35, green: 0.65, blue: 0.75), Color(red: 0.15, green: 0.35, blue: 0.45)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                    .frame(width: 38, height: 38)

                                if auth.isSignedIn, let initial = auth.userDisplayName.first {
                                    Text(String(initial).uppercased())
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                } else {
                                    Image(systemName: "music.note.list")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.white)
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(userProfileName)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(.white.opacity(0.6))
                                    .tracking(1.0)

                                Text(shelf.title)
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(shelf.title)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)

                            if let sub = shelf.subtitle {
                                Text(sub)
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        Button(action: {
                            catalog.selectSection(.explore)
                        }) {
                            Text("More")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white.opacity(0.85))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)

                        let currentIdx = shelfScrollPositions[shelf.id] ?? 0
                        let canScrollLeft = currentIdx > 0
                        let canScrollRight = currentIdx < max(0, shelf.cards.count - 1)

                        Button(action: {
                            let target = max(0, currentIdx - 2)
                            shelfScrollPositions[shelf.id] = target
                            if target < shelf.cards.count {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    proxy.scrollTo("\(shelf.id)_\(target)", anchor: .leading)
                                }
                            }
                        }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white.opacity(canScrollLeft ? 0.9 : 0.3))
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                        .disabled(!canScrollLeft)

                        Button(action: {
                            let target = min(max(0, shelf.cards.count - 1), currentIdx + 2)
                            shelfScrollPositions[shelf.id] = target
                            if target < shelf.cards.count {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    proxy.scrollTo("\(shelf.id)_\(target)", anchor: .leading)
                                }
                            }
                        }) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white.opacity(canScrollRight ? 0.9 : 0.3))
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                        .disabled(!canScrollRight)
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(Array(shelf.cards.enumerated()), id: \.element.id) { index, card in
                            albumCardView(card: card)
                                .id("\(shelf.id)_\(index)")
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - Album Card View with Real AsyncImage Thumbnail
    private func albumCardView(card: CatalogCard) -> some View {
        let isHovered = hoveredCardId == card.id
        return Button(action: {
            HapticsManager.shared.playPause()
            catalog.playCard(card)
        }) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .center) {
                    // Real Thumbnail with AsyncImage
                    Group {
                        if let url = URL(string: card.artworkUrl), !card.artworkUrl.isEmpty {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 154, height: 154)
                                        .clipped()
                                case .empty:
                                    cardPlaceholder(isShimmer: true)
                                case .failure:
                                    cardPlaceholder(isShimmer: false)
                                @unknown default:
                                    cardPlaceholder(isShimmer: false)
                                }
                            }
                        } else {
                            cardPlaceholder(isShimmer: false)
                        }
                    }
                    .frame(width: 154, height: 154)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Badge if present (HOT, MIX, CHART)
                    if let badge = card.badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(red: 1.0, green: 0.16, blue: 0.28).opacity(0.9))
                            )
                            .padding(8)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    }

                    // Hover Play Button (Centered White Play Button matching Spotify / Apple Music / Image 1)
                    if isHovered {
                        ZStack {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 44, height: 44)
                                .shadow(color: Color.black.opacity(0.4), radius: 8, x: 0, y: 3)

                            Image(systemName: "play.fill")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                                .offset(x: 1.5)
                        }
                        .transition(.scale(scale: 0.85).combined(with: .opacity))
                    }
                }
                .frame(width: 154, height: 154)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: isHovered ? colorExtractor.primaryColor.opacity(0.4) : Color.black.opacity(0.3), radius: isHovered ? 12 : 6, x: 0, y: isHovered ? 6 : 3)
                .scaleEffect(isHovered ? 1.03 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isHovered)

                VStack(alignment: .leading, spacing: 3) {
                    Text(card.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text(card.subtitle)
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundColor(.white.opacity(0.6))
                        .lineLimit(1)
                }
                .frame(width: 154, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .onHover { hovered in
            hoveredCardId = hovered ? card.id : nil
        }
    }

    private func cardPlaceholder(isShimmer: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.12), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Image(systemName: "music.note")
                .font(.system(size: 36))
                .foregroundColor(.white.opacity(0.35))
        }
        .frame(width: 150, height: 150)
    }

    // MARK: - Songs Table Section
    private func songsTableSection(title: String, tracks: [CatalogTrack]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 2) {
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    songRowView(index: index + 1, track: track)
                }
            }
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white.opacity(0.03))
            )
        }
    }

    private func songRowView(index: Int, track: CatalogTrack) -> some View {
        let isHovered = hoveredTrackId == track.id
        return HStack(spacing: 14) {
            // Track Index / Play icon
            ZStack {
                if isHovered {
                    Image(systemName: "play.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(red: 1.0, green: 0.16, blue: 0.28))
                } else {
                    Text("\(index)")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white.opacity(0.4))
                }
            }
            .frame(width: 22)

            // Mini Artwork Thumbnail with AsyncImage
            Group {
                if let url = URL(string: track.artworkUrl), !track.artworkUrl.isEmpty {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 36, height: 36)
                                .clipped()
                        case .empty, .failure:
                            miniSongPlaceholder
                        @unknown default:
                            miniSongPlaceholder
                        }
                    }
                } else {
                    miniSongPlaceholder
                }
            }
            .frame(width: 36, height: 36)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            // Track & Artist Info
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Text(track.artist)
                    .font(.system(size: 11.5, weight: .regular))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer()

            // Album
            if !track.album.isEmpty {
                Text(track.album)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
                    .frame(maxWidth: 160, alignment: .leading)
            }

            // Duration
            Text(track.duration)
                .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))
                .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isHovered ? Color.white.opacity(0.08) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            HapticsManager.shared.playPause()
            catalog.playTrack(track)
        }
        .onHover { hovered in
            hoveredTrackId = hovered ? track.id : nil
        }
    }

    private var miniSongPlaceholder: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(Color.white.opacity(0.08))
            .frame(width: 36, height: 36)
            .overlay(
                Image(systemName: "music.note")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.4))
            )
    }
}
