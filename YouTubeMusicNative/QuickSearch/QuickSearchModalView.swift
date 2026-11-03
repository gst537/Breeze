import SwiftUI
import AppKit

public struct QuickActionItem: Identifiable {
    public let id = UUID()
    public let title: String
    public let subtitle: String
    public let icon: String
    public let query: String

    public init(title: String, subtitle: String, icon: String, query: String) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.query = query
    }
}

public struct QuickSearchModalView: View {
    @ObservedObject var appState: AppState

    @State private var queryText: String = ""
    @State private var suggestions: [String] = []
    @State private var selectedIndex: Int = 0
    @FocusState private var isFieldFocused: Bool

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)
    private let crimsonGradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.22, blue: 0.32), Color(red: 0.86, green: 0.05, blue: 0.16)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private let quickActions: [QuickActionItem] = [
        QuickActionItem(title: "Top Hits & Charts", subtitle: "Trending global tracks", icon: "flame.fill", query: "Top Hits"),
        QuickActionItem(title: "Liked Music", subtitle: "Play your favorite songs", icon: "heart.fill", query: "Liked Songs"),
        QuickActionItem(title: "Deep Focus & Study", subtitle: "Chill beats & lo-fi", icon: "brain.head.profile", query: "Lo-Fi Deep Focus"),
        QuickActionItem(title: "Acoustic Chill", subtitle: "Relaxing unplugged vibes", icon: "guitars.fill", query: "Chill Acoustic")
    ]

    public init(appState: AppState = .shared) {
        self.appState = appState
    }

    public var body: some View {
        ZStack {
            // Dismissable backdrop blur
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture {
                    appState.hideQuickSearch()
                }

            // Raycast Palette Card
            VStack(spacing: 0) {
                // Search Input Header
                searchHeaderView

                Divider()
                    .opacity(0.2)

                // Content: Empty Quick Actions OR Live Results
                if queryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    quickActionsGrid
                } else {
                    suggestionsListView
                }

                Divider()
                    .opacity(0.2)

                // Footer Bar
                footerBarView
            }
            .frame(width: 600)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.22), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.55), radius: 32, x: 0, y: 16)
        }
        .background(
            Button("") {
                appState.hideQuickSearch()
            }
            .keyboardShortcut(.escape, modifiers: [])
            .opacity(0)
        )
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                isFieldFocused = true
            }
        }
    }

    // MARK: - Search Header
    private var searchHeaderView: some View {
        HStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(queryText.isEmpty ? .secondary : crimson)

            TextField("Search songs, artists, playlists… (↩ to play)", text: $queryText)
                .textFieldStyle(.plain)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.primary)
                .focused($isFieldFocused)
                .onChange(of: queryText) { newQuery in
                    handleQueryChange(newQuery)
                }
                .onSubmit {
                    commitSearch()
                }

            if !queryText.isEmpty {
                Button(action: {
                    queryText = ""
                    suggestions = []
                    selectedIndex = 0
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            Button(action: {
                appState.hideQuickSearch()
            }) {
                Text("ESC")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.8))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }

    // MARK: - Quick Actions Grid (Empty State)
    private var quickActionsGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("QUICK DISCOVERY")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(.secondary.opacity(0.7))
                .padding(.horizontal, 16)
                .padding(.top, 12)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(quickActions) { action in
                    Button(action: {
                        appState.searchAndPlay(query: action.query)
                        appState.hideQuickSearch()
                    }) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(crimson.opacity(0.12))
                                    .frame(width: 34, height: 34)

                                Image(systemName: action.icon)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(crimson)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(action.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.primary)

                                Text(action.subtitle)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.secondary.opacity(0.4))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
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
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Suggestions List
    private var suggestionsListView: some View {
        ScrollView {
            LazyVStack(spacing: 4) {
                // Top result play row
                resultRow(
                    title: queryText,
                    subtitle: "Play top match on YouTube Music",
                    icon: "play.circle.fill",
                    isSelected: selectedIndex == 0,
                    index: 0
                )

                ForEach(Array(suggestions.enumerated()), id: \.offset) { index, item in
                    let rowIdx = index + 1
                    resultRow(
                        title: item,
                        subtitle: "Search & Play",
                        icon: "music.note",
                        isSelected: selectedIndex == rowIdx,
                        index: rowIdx
                    )
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 10)
        }
        .frame(maxHeight: 260)
    }

    private func resultRow(title: String, subtitle: String, icon: String, isSelected: Bool, index: Int) -> some View {
        Button(action: {
            selectedIndex = index
            commitSearch()
        }) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(isSelected ? crimson : .secondary)
                    .frame(width: 22)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if isSelected {
                    HStack(spacing: 4) {
                        Text("Play")
                            .font(.system(size: 11, weight: .semibold))
                        Image(systemName: "return")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3.5)
                    .background(crimsonGradient)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.12) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Footer Bar
    private var footerBarView: some View {
        HStack(spacing: 16) {
            HStack(spacing: 4) {
                Image(systemName: "arrow.up.and.down")
                    .font(.system(size: 10))
                Text("Navigate")
                    .font(.system(size: 10.5, weight: .medium))
            }
            .foregroundColor(.secondary.opacity(0.8))

            HStack(spacing: 4) {
                Image(systemName: "return")
                    .font(.system(size: 10))
                Text("Play Track")
                    .font(.system(size: 10.5, weight: .medium))
            }
            .foregroundColor(.secondary.opacity(0.8))

            HStack(spacing: 4) {
                Text("ESC")
                    .font(.system(size: 9.5, weight: .bold))
                Text("Close")
                    .font(.system(size: 10.5, weight: .medium))
            }
            .foregroundColor(.secondary.opacity(0.8))

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    private func handleQueryChange(_ newQuery: String) {
        let trimmed = newQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        selectedIndex = 0
        guard !trimmed.isEmpty else {
            suggestions = []
            return
        }

        WebViewManager.shared.fetchSearchSuggestions(query: trimmed) { fetched in
            DispatchQueue.main.async {
                self.suggestions = fetched
            }
        }
    }

    private func commitSearch() {
        let trimmed = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let targetQuery: String
        if selectedIndex > 0 && selectedIndex - 1 < suggestions.count {
            targetQuery = suggestions[selectedIndex - 1]
        } else {
            targetQuery = trimmed
        }

        appState.searchAndPlay(query: targetQuery)
        appState.hideQuickSearch()
    }
}

