import SwiftUI
import AppKit

public struct SearchResultItem: Identifiable, Hashable {
    public let id = UUID()
    public let query: String
    public let isDirectQuery: Bool

    public init(query: String, isDirectQuery: Bool = false) {
        self.query = query
        self.isDirectQuery = isDirectQuery
    }
}

public struct QuickSearchView: View {
    @ObservedObject var appState: AppState
    let onDismiss: () -> Void

    @State private var queryText: String = ""
    @State private var suggestions: [String] = []
    @State private var selectedIndex: Int = 0
    @State private var isSearching: Bool = false

    private let crimson = Color(red: 1.0, green: 0.16, blue: 0.28)

    public init(appState: AppState = .shared, onDismiss: @escaping () -> Void = {}) {
        self.appState = appState
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Search Input Header
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(queryText.isEmpty ? .secondary : crimson)

                TextField("Search songs, artists, albums… (↩ to play)", text: $queryText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.primary)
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

                // Keyboard indicator
                Text("ESC to close")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondary.opacity(0.6))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.06)))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)

            Divider()
                .opacity(0.25)

            // Results / Suggestions List
            if !queryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            // Direct query play row
                            resultRow(
                                title: queryText,
                                subtitle: "Play top result on YouTube Music",
                                icon: "play.circle.fill",
                                isSelected: selectedIndex == 0,
                                index: 0
                            )
                            .id(0)

                            // Suggestions from YouTube Music
                            ForEach(Array(suggestions.enumerated()), id: \.offset) { index, item in
                                let rowIdx = index + 1
                                resultRow(
                                    title: item,
                                    subtitle: "Search & Play",
                                    icon: "music.note",
                                    isSelected: selectedIndex == rowIdx,
                                    index: rowIdx
                                )
                                .id(rowIdx)
                            }
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 8)
                    }
                }
                .frame(maxHeight: 240)
            } else {
                emptyPromptView
            }
        }
        .frame(width: 540)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.2), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.45), radius: 24, x: 0, y: 12)
        .onAppear {
            selectedIndex = 0
        }
    }

    private func resultRow(title: String, subtitle: String, icon: String, isSelected: Bool, index: Int) -> some View {
        Button(action: {
            selectedIndex = index
            commitSearch()
        }) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(isSelected ? crimson : .secondary)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .medium))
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
                            .font(.system(size: 10.5, weight: .semibold))
                        Image(systemName: "return")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(crimson)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(crimson.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.1) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }

    private var emptyPromptView: some View {
        HStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 12))
                .foregroundColor(crimson)
            Text("Instant Spotlight Search • Type any song, artist, or playlist and hit ↩")
                .font(.system(size: 11.5, weight: .regular))
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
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
        onDismiss()
    }

    public func selectNext() {
        let total = 1 + suggestions.count
        if total > 0 {
            selectedIndex = (selectedIndex + 1) % total
        }
    }

    public func selectPrevious() {
        let total = 1 + suggestions.count
        if total > 0 {
            selectedIndex = (selectedIndex - 1 + total) % total
        }
    }

    public func submitCurrent() {
        commitSearch()
    }
}
