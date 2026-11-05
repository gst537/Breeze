import Foundation

public protocol YTMusicClientProtocol {
    func fetchHome() async throws -> (shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard])
    func search(query: String, filter: SearchFilter?) async throws -> SearchResultsPayload
    func fetchSearchSuggestions(query: String) async throws -> [String]
    func fetchNextQueue(videoId: String, playlistId: String?) async throws -> PlaybackQueuePayload
    func fetchLyrics(videoId: String) async throws -> [LyricLine]
}

public enum YTMusicClientError: LocalizedError {
    case invalidURL(String)
    case networkError(Error)
    case httpError(statusCode: Int, responseBody: String?)
    case decodingError(Error)
    case emptyResponse

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let endpoint):
            return "Invalid InnerTube endpoint URL: \(endpoint)"
        case .networkError(let err):
            return "Network connection error: \(err.localizedDescription)"
        case .httpError(let code, let body):
            return "InnerTube HTTP error \(code): \(body ?? "")"
        case .decodingError(let err):
            return "Failed to decode InnerTube payload: \(err.localizedDescription)"
        case .emptyResponse:
            return "InnerTube returned an empty response."
        }
    }
}

/// Standalone URLSession-based client communicating directly with YouTube Music InnerTube API (`/youtubei/v1/`).
public final class YTMusicClient: YTMusicClientProtocol {
    public static let shared = YTMusicClient()

    private let session: URLSession
    private let cookieSyncManager: CookieSyncManager
    private let baseURL = "https://music.youtube.com/youtubei/v1"

    public init(session: URLSession = .shared, cookieSyncManager: CookieSyncManager = .shared) {
        self.session = session
        self.cookieSyncManager = cookieSyncManager
    }

    // MARK: - Request Builder

    public func buildRequest(endpoint: String, bodyData: Data) -> URLRequest {
        let endpointClean = endpoint.hasPrefix("/") ? String(endpoint.dropFirst()) : endpoint
        let fullURLString = "\(baseURL)/\(endpointClean)"
        guard let url = URL(string: fullURLString) else {
            fatalError("Invalid InnerTube endpoint URL: \(fullURLString)")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = bodyData

        // Standard InnerTube Web Client Headers
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("https://music.youtube.com", forHTTPHeaderField: "Origin")
        request.setValue("https://music.youtube.com/", forHTTPHeaderField: "Referer")
        request.setValue("https://music.youtube.com", forHTTPHeaderField: "X-Origin")
        request.setValue("67", forHTTPHeaderField: "X-YouTube-Client-Name")
        request.setValue("1.20240101.01.00", forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue("0", forHTTPHeaderField: "X-Goog-AuthUser")

        // Injected cookies from WebKit observer
        let cookieString = cookieSyncManager.cookieHeaderString()
        if !cookieString.isEmpty {
            request.setValue(cookieString, forHTTPHeaderField: "Cookie")
        }

        // Dynamic cryptographic SAPISIDHASH auth header (omitted if not authenticated)
        if let authHeader = cookieSyncManager.authorizationHeader() {
            request.setValue(authHeader, forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func executeRequest<T: Decodable>(endpoint: String, body: Encodable) async throws -> T {
        let encoder = JSONEncoder()
        let bodyData: Data
        do {
            bodyData = try encoder.encode(body)
        } catch {
            throw YTMusicClientError.decodingError(error)
        }

        let request = buildRequest(endpoint: endpoint, bodyData: bodyData)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw YTMusicClientError.networkError(error)
        }

        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                let bodyString = String(data: data, encoding: .utf8)
                throw YTMusicClientError.httpError(statusCode: httpResponse.statusCode, responseBody: bodyString)
            }
        }

        guard !data.isEmpty else {
            throw YTMusicClientError.emptyResponse
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            throw YTMusicClientError.decodingError(error)
        }
    }

    // MARK: - Public InnerTube API Endpoints

    /// Fetches the Home feed (`/browse` with `browseId: FEmusic_home`).
    public func fetchHome() async throws -> (shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard]) {
        let requestBody = InnerTubeBrowseRequest(browseId: "FEmusic_home")
        let response: InnerTubeBrowseResponse = try await executeRequest(endpoint: "browse", body: requestBody)
        return InnerTubeHomeParser.parse(response: response)
    }

    /// Searches YouTube Music with an optional category filter (`/search`).
    public func search(query: String, filter: SearchFilter? = nil) async throws -> SearchResultsPayload {
        let requestBody = InnerTubeSearchRequest(query: query, params: filter?.paramValue)
        let response: InnerTubeSearchResponse = try await executeRequest(endpoint: "search", body: requestBody)
        return InnerTubeSearchParser.parse(response: response)
    }

    /// Fetches autocomplete suggestions (`/music/get_search_suggestions`).
    public func fetchSearchSuggestions(query: String) async throws -> [String] {
        let requestBody = InnerTubeSuggestionsRequest(input: query)
        let response: InnerTubeSuggestionsResponse = try await executeRequest(endpoint: "music/get_search_suggestions", body: requestBody)
        return InnerTubeSuggestionsParser.parse(response: response)
    }

    /// Fetches the watch next queue and recommendations (`/next`).
    public func fetchNextQueue(videoId: String, playlistId: String? = nil) async throws -> PlaybackQueuePayload {
        let requestBody = InnerTubeNextRequest(videoId: videoId, playlistId: playlistId)
        let response: InnerTubeNextResponse = try await executeRequest(endpoint: "next", body: requestBody)
        return InnerTubeNextQueueParser.parse(response: response)
    }

    /// Fetches track player details and metadata (`/player`).
    public func fetchPlayer(videoId: String) async throws -> InnerTubePlayerResponse {
        let requestBody = InnerTubePlayerRequest(videoId: videoId)
        return try await executeRequest(endpoint: "player", body: requestBody)
    }

    /// Fetches user's Liked Music playlist (`/browse` with `browseId: VLLM`).
    public func fetchLikedTracks() async throws -> [CatalogTrack] {
        let requestBody = InnerTubeBrowseRequest(browseId: "VLLM")
        let response: InnerTubeBrowseResponse = try await executeRequest(endpoint: "browse", body: requestBody)
        let parsed = InnerTubeHomeParser.parse(response: response)
        if !parsed.trendingTracks.isEmpty {
            return parsed.trendingTracks
        }
        // Fallback: extract tracks from cards
        var tracks: [CatalogTrack] = []
        for shelf in parsed.shelves {
            for card in shelf.cards {
                tracks.append(CatalogTrack(
                    title: card.title,
                    artist: card.subtitle,
                    artworkUrl: card.artworkUrl,
                    videoId: card.videoId
                ))
            }
        }
        return tracks
    }

    /// Fetches synchronized or plain lyrics using InnerTube with LRCLIB fallback.
    public func fetchLyrics(videoId: String) async throws -> [LyricLine] {
        // Step 1: Discover lyrics browseId from /next queue
        do {
            let nextQueue = try await fetchNextQueue(videoId: videoId)
            if let lyricsBrowseId = nextQueue.lyricsBrowseId, !lyricsBrowseId.isEmpty {
                let browseBody = InnerTubeBrowseRequest(browseId: lyricsBrowseId)
                let browseResponse: InnerTubeBrowseResponse = try await executeRequest(endpoint: "browse", body: browseBody)
                let lines = InnerTubeLyricsParser.parse(response: browseResponse)
                if !lines.isEmpty {
                    return lines
                }
            }
        } catch {
            // Proceed to fallback
        }

        // Step 2: Fallback to LRCLIB using player details
        do {
            let player = try await fetchPlayer(videoId: videoId)
            let title = player.videoDetails?.title ?? ""
            let artist = player.videoDetails?.author ?? ""

            if !title.isEmpty {
                if let lines = try await fetchLRCLIBLyrics(title: title, artist: artist) {
                    return lines
                }
            }
        } catch {
            // Ignored
        }

        return []
    }

    private func fetchLRCLIBLyrics(title: String, artist: String) async throws -> [LyricLine]? {
        guard var components = URLComponents(string: "https://lrclib.net/api/get") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "track_name", value: title),
            URLQueryItem(name: "artist_name", value: artist)
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue("YTMusicNative/1.0 (https://github.com/tarungs)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 8.0

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            return nil
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        if let synced = json["syncedLyrics"] as? String, !synced.isEmpty {
            let parsed = LyricsManager.parseLRC(synced)
            if !parsed.isEmpty {
                return parsed
            }
        }

        if let plain = json["plainLyrics"] as? String, !plain.isEmpty {
            return InnerTubeLyricsParser.parseLyricsText(plain)
        }

        return nil
    }
}
