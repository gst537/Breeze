import Foundation
import Combine

public struct QuickBookmark: Identifiable, Codable, Equatable {
    public var id: UUID
    public var title: String
    public var subtitle: String
    public var icon: String
    public var query: String

    public init(id: UUID = UUID(), title: String, subtitle: String, icon: String = "bookmark.fill", query: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.query = query
    }
}

public final class QuickSearchManager: ObservableObject {
    public static let shared = QuickSearchManager()

    @Published public private(set) var recentSearches: [String] = []
    @Published public private(set) var pinnedBookmarks: [QuickBookmark] = []

    private let defaults = UserDefaults.standard
    private let recentsKey = "YTMRecentSearches"
    private let pinnedKey = "YTMPinnedBookmarks"
    private let maxRecents = 10

    public init() {
        loadRecents()
        loadBookmarks()
    }

    public func addRecentSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        var current = recentSearches.filter { $0.caseInsensitiveCompare(trimmed) != .orderedSame }
        current.insert(trimmed, at: 0)
        if current.count > maxRecents {
            current = Array(current.prefix(maxRecents))
        }
        recentSearches = current
        defaults.set(current, forKey: recentsKey)
    }

    public func removeRecentSearch(_ query: String) {
        recentSearches.removeAll { $0.caseInsensitiveCompare(query) == .orderedSame }
        defaults.set(recentSearches, forKey: recentsKey)
    }

    public func clearAllRecents() {
        recentSearches.removeAll()
        defaults.removeObject(forKey: recentsKey)
    }

    public func pinBookmark(title: String, subtitle: String = "Pinned Bookmark", icon: String = "pin.fill", query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if !pinnedBookmarks.contains(where: { $0.query.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            let item = QuickBookmark(title: title, subtitle: subtitle, icon: icon, query: trimmed)
            pinnedBookmarks.append(item)
            saveBookmarks()
        }
    }

    public func unpinBookmark(query: String) {
        pinnedBookmarks.removeAll { $0.query.caseInsensitiveCompare(query) == .orderedSame }
        saveBookmarks()
    }

    public func isPinned(query: String) -> Bool {
        return pinnedBookmarks.contains(where: { $0.query.caseInsensitiveCompare(query) == .orderedSame })
    }

    private func loadRecents() {
        if let stored = defaults.stringArray(forKey: recentsKey) {
            recentSearches = stored
        }
    }

    private func loadBookmarks() {
        guard let data = defaults.data(forKey: pinnedKey),
              let decoded = try? JSONDecoder().decode([QuickBookmark].self, from: data) else {
            return
        }
        pinnedBookmarks = decoded
    }

    private func saveBookmarks() {
        if let encoded = try? JSONEncoder().encode(pinnedBookmarks) {
            defaults.set(encoded, forKey: pinnedKey)
        }
    }
}

