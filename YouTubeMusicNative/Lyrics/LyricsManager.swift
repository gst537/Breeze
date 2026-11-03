import Foundation
import Combine

public struct LyricLine: Identifiable, Equatable {
    public let id = UUID()
    public let startTime: TimeInterval
    public let text: String

    public init(startTime: TimeInterval, text: String) {
        self.startTime = startTime
        self.text = text
    }
}

public final class LyricsManager: ObservableObject {
    public static let shared = LyricsManager()

    @Published public private(set) var lines: [LyricLine] = []
    @Published public private(set) var activeLineIndex: Int? = nil
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var hasSyncedLyrics: Bool = false
    @Published public private(set) var rawPlainText: String = ""

    private var lyricsCache: [String: [LyricLine]] = [:]
    private var activeTask: URLSessionDataTask?
    private var currentTrackKey: String = ""
    private var cancellables = Set<AnyCancellable>()

    private init() {}

    // MARK: - Synchronized Line Tracking
    public func updateCurrentTime(_ currentTime: TimeInterval) {
        guard !lines.isEmpty else {
            if activeLineIndex != nil {
                activeLineIndex = nil
            }
            return
        }

        // Find the most recent line whose startTime <= currentTime
        let matchedIndex = lines.lastIndex(where: { $0.startTime <= currentTime })
        if matchedIndex != activeLineIndex {
            activeLineIndex = matchedIndex
        }
    }

    // MARK: - Lyrics Fetching & Hybrid Fallback
    public func fetchLyrics(for track: TrackState) {
        let trimmedTitle = track.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            clear()
            return
        }

        let key = cacheKey(artist: track.artist, title: track.title)
        if key == currentTrackKey, (!lines.isEmpty || !rawPlainText.isEmpty) {
            updateCurrentTime(track.currentTime)
            return
        }

        currentTrackKey = key

        // Check in-memory cache
        if let cached = lyricsCache[key] {
            self.lines = cached
            self.hasSyncedLyrics = !cached.isEmpty
            self.rawPlainText = ""
            self.isLoading = false
            self.updateCurrentTime(track.currentTime)
            return
        }

        activeTask?.cancel()
        activeTask = nil
        isLoading = true
        lines = []
        hasSyncedLyrics = false
        rawPlainText = ""
        activeLineIndex = nil

        // Clean title for search (remove suffixes like "(Official Music Video)", "[Remix]", etc.)
        let cleanTitle = sanitizeTitle(trimmedTitle)
        let cleanArtist = sanitizeArtist(track.artist)

        guard var components = URLComponents(string: "https://lrclib.net/api/get") else {
            isLoading = false
            return
        }

        var queryItems = [
            URLQueryItem(name: "track_name", value: cleanTitle),
            URLQueryItem(name: "artist_name", value: cleanArtist)
        ]
        if !track.album.isEmpty {
            queryItems.append(URLQueryItem(name: "album_name", value: track.album))
        }
        if track.duration > 0 {
            queryItems.append(URLQueryItem(name: "duration", value: String(Int(track.duration))))
        }
        components.queryItems = queryItems

        guard let requestUrl = components.url else {
            isLoading = false
            return
        }

        var request = URLRequest(url: requestUrl, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 8.0)
        request.setValue("YTMusicNative/1.0 (https://github.com/tarungs)", forHTTPHeaderField: "User-Agent")

        activeTask = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error as NSError?, error.code == NSURLErrorCancelled {
                return
            }

            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                DispatchQueue.main.async {
                    if self.currentTrackKey == key {
                        self.isLoading = false
                    }
                }
                return
            }

            let syncedLRC = json["syncedLyrics"] as? String
            let plainLyrics = json["plainLyrics"] as? String

            let parsedLines: [LyricLine]
            if let synced = syncedLRC, !synced.isEmpty {
                parsedLines = LyricsManager.parseLRC(synced)
            } else {
                parsedLines = []
            }

            DispatchQueue.main.async {
                guard self.currentTrackKey == key else { return }
                self.isLoading = false

                if !parsedLines.isEmpty {
                    self.lines = parsedLines
                    self.hasSyncedLyrics = true
                    self.rawPlainText = ""
                    self.lyricsCache[key] = parsedLines
                    self.updateCurrentTime(track.currentTime)
                } else if let plain = plainLyrics, !plain.isEmpty {
                    self.lines = []
                    self.hasSyncedLyrics = false
                    self.rawPlainText = plain
                } else {
                    self.lines = []
                    self.hasSyncedLyrics = false
                    self.rawPlainText = ""
                }
            }
        }
        activeTask?.resume()
    }

    public func clear() {
        activeTask?.cancel()
        activeTask = nil
        currentTrackKey = ""
        lines = []
        activeLineIndex = nil
        isLoading = false
        hasSyncedLyrics = false
        rawPlainText = ""
    }

    // MARK: - LRC Parser
    public static func parseLRC(_ lrcString: String) -> [LyricLine] {
        var result: [LyricLine] = []
        let pattern = #"\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\](.*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return []
        }

        let lines = lrcString.components(separatedBy: .newlines)
        for line in lines {
            let nsString = line as NSString
            let matches = regex.matches(in: line, options: [], range: NSRange(location: 0, length: nsString.length))
            guard let match = matches.first, match.numberOfRanges >= 5 else { continue }

            let minStr = nsString.substring(with: match.range(at: 1))
            let secStr = nsString.substring(with: match.range(at: 2))
            let fracRange = match.range(at: 3)
            let fracStr = fracRange.location != NSNotFound ? nsString.substring(with: fracRange) : "0"
            let text = nsString.substring(with: match.range(at: 4)).trimmingCharacters(in: .whitespaces)

            guard let mins = Double(minStr), let secs = Double(secStr) else { continue }
            let fracDiv = pow(10.0, Double(fracStr.count))
            let frac = (Double(fracStr) ?? 0.0) / (fracDiv > 0 ? fracDiv : 100.0)
            let totalSeconds = (mins * 60.0) + secs + frac

            // Keep all lines or lines with actual text
            result.append(LyricLine(startTime: totalSeconds, text: text))
        }

        return result.sorted(by: { $0.startTime < $1.startTime })
    }

    // MARK: - Sanitation Helpers
    private func cacheKey(artist: String, title: String) -> String {
        return "\(artist.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())::\(title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())"
    }

    private func sanitizeTitle(_ raw: String) -> String {
        var s = raw
        // Remove text in parentheses/brackets like (Official Music Video), [Remix], etc.
        let patterns = [
            #"\s*[\(\[](?:(?:Official\s*)?(?:Music\s*|Lyric\s*)?Video|Audio|Visualizer|HD|HQ|4K)[\)\]]"#,
            #"\s*[\(\[](?:feat\.|ft\.)[^()\[\]]+[\)\]]"#,
            #"\s*-\s*Official.*"#
        ]
        for p in patterns {
            if let r = try? NSRegularExpression(pattern: p, options: [.caseInsensitive]) {
                s = r.stringByReplacingMatches(in: s, range: NSRange(location: 0, length: (s as NSString).length), withTemplate: "")
            }
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func sanitizeArtist(_ raw: String) -> String {
        let parts = raw.components(separatedBy: ",")
        return parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? raw
    }
}

