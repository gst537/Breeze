import Foundation

// MARK: - Core Common Primitives

public struct InnerTubeContextPayload: Codable {
    public let client: InnerTubeClientInfo

    public init(
        clientName: String = "WEB_REMIX",
        clientVersion: String = "1.20240101.01.00",
        hl: String = "en",
        gl: String = "US"
    ) {
        self.client = InnerTubeClientInfo(clientName: clientName, clientVersion: clientVersion, hl: hl, gl: gl)
    }
}

public struct InnerTubeClientInfo: Codable {
    public let clientName: String
    public let clientVersion: String
    public let hl: String
    public let gl: String

    public init(clientName: String, clientVersion: String, hl: String, gl: String) {
        self.clientName = clientName
        self.clientVersion = clientVersion
        self.hl = hl
        self.gl = gl
    }
}

public struct InnerTubeRuns: Codable {
    public let runs: [InnerTubeRun]?

    public init(runs: [InnerTubeRun]?) {
        self.runs = runs
    }

    public var text: String {
        runs?.compactMap { $0.text }.joined() ?? ""
    }
}

public struct InnerTubeRun: Codable {
    public let text: String?
    public let bold: Bool?
    public let navigationEndpoint: InnerTubeNavigationEndpoint?

    public init(text: String?, bold: Bool? = nil, navigationEndpoint: InnerTubeNavigationEndpoint? = nil) {
        self.text = text
        self.bold = bold
        self.navigationEndpoint = navigationEndpoint
    }
}

public struct InnerTubeThumbnails: Codable {
    public let thumbnails: [InnerTubeThumbnail]?

    public init(thumbnails: [InnerTubeThumbnail]?) {
        self.thumbnails = thumbnails
    }

    public var bestUrl: String {
        thumbnails?.last?.url ?? ""
    }
}

public struct InnerTubeThumbnail: Codable {
    public let url: String
    public let width: Int?
    public let height: Int?

    public init(url: String, width: Int? = nil, height: Int? = nil) {
        self.url = url
        self.width = width
        self.height = height
    }
}

public struct InnerTubeNavigationEndpoint: Codable {
    public let watchEndpoint: InnerTubeWatchEndpoint?
    public let browseEndpoint: InnerTubeBrowseEndpoint?

    public init(watchEndpoint: InnerTubeWatchEndpoint? = nil, browseEndpoint: InnerTubeBrowseEndpoint? = nil) {
        self.watchEndpoint = watchEndpoint
        self.browseEndpoint = browseEndpoint
    }
}

public struct InnerTubeWatchEndpoint: Codable {
    public let videoId: String?
    public let playlistId: String?

    public init(videoId: String? = nil, playlistId: String? = nil) {
        self.videoId = videoId
        self.playlistId = playlistId
    }
}

public struct InnerTubeBrowseEndpoint: Codable {
    public let browseId: String?

    public init(browseId: String? = nil) {
        self.browseId = browseId
    }
}

// MARK: - Browse Models

public struct InnerTubeBrowseRequest: Codable {
    public let context: InnerTubeContextPayload
    public let browseId: String?
    public let continuation: String?

    public init(browseId: String? = nil, continuation: String? = nil, context: InnerTubeContextPayload = InnerTubeContextPayload()) {
        self.context = context
        self.browseId = browseId
        self.continuation = continuation
    }
}

public struct InnerTubeBrowseResponse: Codable {
    public let contents: InnerTubeBrowseContents?
    public let continuationContents: InnerTubeSectionListContinuation?

    public init(contents: InnerTubeBrowseContents? = nil, continuationContents: InnerTubeSectionListContinuation? = nil) {
        self.contents = contents
        self.continuationContents = continuationContents
    }
}

public struct InnerTubeSectionListContinuation: Codable {
    public let sectionListContinuation: InnerTubeSectionListRenderer?

    public init(sectionListContinuation: InnerTubeSectionListRenderer? = nil) {
        self.sectionListContinuation = sectionListContinuation
    }
}

public struct InnerTubeBrowseContents: Codable {
    public let singleColumnBrowseResultsRenderer: InnerTubeSingleColumnBrowseResultsRenderer?
    public let sectionListRenderer: InnerTubeSectionListRenderer?

    public init(
        singleColumnBrowseResultsRenderer: InnerTubeSingleColumnBrowseResultsRenderer? = nil,
        sectionListRenderer: InnerTubeSectionListRenderer? = nil
    ) {
        self.singleColumnBrowseResultsRenderer = singleColumnBrowseResultsRenderer
        self.sectionListRenderer = sectionListRenderer
    }
}

public struct InnerTubeSingleColumnBrowseResultsRenderer: Codable {
    public let tabs: [InnerTubeTab]?

    public init(tabs: [InnerTubeTab]? = nil) {
        self.tabs = tabs
    }
}

public struct InnerTubeTab: Codable {
    public let tabRenderer: InnerTubeTabRenderer?

    public init(tabRenderer: InnerTubeTabRenderer? = nil) {
        self.tabRenderer = tabRenderer
    }
}

public struct InnerTubeTabRenderer: Codable {
    public let title: String?
    public let endpoint: InnerTubeNavigationEndpoint?
    public let content: InnerTubeTabContent?

    public init(title: String? = nil, endpoint: InnerTubeNavigationEndpoint? = nil, content: InnerTubeTabContent? = nil) {
        self.title = title
        self.endpoint = endpoint
        self.content = content
    }
}

public struct InnerTubeTabContent: Codable {
    public let sectionListRenderer: InnerTubeSectionListRenderer?
    public let musicQueueRenderer: InnerTubeMusicQueueRenderer?

    public init(sectionListRenderer: InnerTubeSectionListRenderer? = nil, musicQueueRenderer: InnerTubeMusicQueueRenderer? = nil) {
        self.sectionListRenderer = sectionListRenderer
        self.musicQueueRenderer = musicQueueRenderer
    }
}

public struct InnerTubeSectionListRenderer: Codable {
    public let contents: [InnerTubeSectionContent]?

    public init(contents: [InnerTubeSectionContent]? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeSectionContent: Codable {
    public let musicCarouselShelfRenderer: InnerTubeMusicCarouselShelfRenderer?
    public let musicShelfRenderer: InnerTubeMusicShelfRenderer?
    public let musicPlaylistShelfRenderer: InnerTubeMusicPlaylistShelfRenderer?
    public let musicDescriptionShelfRenderer: InnerTubeMusicDescriptionShelfRenderer?
    public let musicCardShelfRenderer: InnerTubeMusicCardShelfRenderer?

    public init(
        musicCarouselShelfRenderer: InnerTubeMusicCarouselShelfRenderer? = nil,
        musicShelfRenderer: InnerTubeMusicShelfRenderer? = nil,
        musicPlaylistShelfRenderer: InnerTubeMusicPlaylistShelfRenderer? = nil,
        musicDescriptionShelfRenderer: InnerTubeMusicDescriptionShelfRenderer? = nil,
        musicCardShelfRenderer: InnerTubeMusicCardShelfRenderer? = nil
    ) {
        self.musicCarouselShelfRenderer = musicCarouselShelfRenderer
        self.musicShelfRenderer = musicShelfRenderer
        self.musicPlaylistShelfRenderer = musicPlaylistShelfRenderer
        self.musicDescriptionShelfRenderer = musicDescriptionShelfRenderer
        self.musicCardShelfRenderer = musicCardShelfRenderer
    }
}

// MARK: - Carousel & Shelf Renderers

public struct InnerTubeMusicCarouselShelfRenderer: Codable {
    public let header: InnerTubeCarouselHeader?
    public let contents: [InnerTubeShelfItem]?

    public init(header: InnerTubeCarouselHeader? = nil, contents: [InnerTubeShelfItem]? = nil) {
        self.header = header
        self.contents = contents
    }
}

public struct InnerTubeCarouselHeader: Codable {
    public let musicCarouselShelfBasicHeaderRenderer: InnerTubeMusicCarouselShelfBasicHeaderRenderer?

    public init(musicCarouselShelfBasicHeaderRenderer: InnerTubeMusicCarouselShelfBasicHeaderRenderer? = nil) {
        self.musicCarouselShelfBasicHeaderRenderer = musicCarouselShelfBasicHeaderRenderer
    }
}

public struct InnerTubeMusicCarouselShelfBasicHeaderRenderer: Codable {
    public let title: InnerTubeRuns?
    public let strapline: InnerTubeRuns?

    public init(title: InnerTubeRuns? = nil, strapline: InnerTubeRuns? = nil) {
        self.title = title
        self.strapline = strapline
    }
}

public struct InnerTubeMusicShelfRenderer: Codable {
    public let title: InnerTubeRuns?
    public let contents: [InnerTubeShelfItem]?

    public init(title: InnerTubeRuns? = nil, contents: [InnerTubeShelfItem]? = nil) {
        self.title = title
        self.contents = contents
    }
}

public struct InnerTubeMusicPlaylistShelfRenderer: Codable {
    public let contents: [InnerTubeShelfItem]?

    public init(contents: [InnerTubeShelfItem]? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeShelfItem: Codable {
    public let musicTwoRowItemRenderer: InnerTubeMusicTwoRowItemRenderer?
    public let musicResponsiveListItemRenderer: InnerTubeMusicResponsiveListItemRenderer?

    public init(
        musicTwoRowItemRenderer: InnerTubeMusicTwoRowItemRenderer? = nil,
        musicResponsiveListItemRenderer: InnerTubeMusicResponsiveListItemRenderer? = nil
    ) {
        self.musicTwoRowItemRenderer = musicTwoRowItemRenderer
        self.musicResponsiveListItemRenderer = musicResponsiveListItemRenderer
    }
}

public struct InnerTubeMusicTwoRowItemRenderer: Codable {
    public let title: InnerTubeRuns?
    public let subtitle: InnerTubeRuns?
    public let thumbnailRenderer: InnerTubeMusicThumbnailRendererWrapper?
    public let navigationEndpoint: InnerTubeNavigationEndpoint?

    public init(
        title: InnerTubeRuns? = nil,
        subtitle: InnerTubeRuns? = nil,
        thumbnailRenderer: InnerTubeMusicThumbnailRendererWrapper? = nil,
        navigationEndpoint: InnerTubeNavigationEndpoint? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.thumbnailRenderer = thumbnailRenderer
        self.navigationEndpoint = navigationEndpoint
    }
}

public struct InnerTubeMusicThumbnailRendererWrapper: Codable {
    public let musicThumbnailRenderer: InnerTubeMusicThumbnailRenderer?

    public init(musicThumbnailRenderer: InnerTubeMusicThumbnailRenderer? = nil) {
        self.musicThumbnailRenderer = musicThumbnailRenderer
    }
}

public struct InnerTubeMusicThumbnailRenderer: Codable {
    public let thumbnail: InnerTubeThumbnails?

    public init(thumbnail: InnerTubeThumbnails? = nil) {
        self.thumbnail = thumbnail
    }
}

public struct InnerTubeMusicResponsiveListItemRenderer: Codable {
    public let flexColumns: [InnerTubeFlexColumn]?
    public let thumbnail: InnerTubeMusicThumbnailRendererWrapper?
    public let playlistItemData: InnerTubePlaylistItemData?
    public let onTap: InnerTubeNavigationEndpoint?
    public let navigationEndpoint: InnerTubeNavigationEndpoint?

    public init(
        flexColumns: [InnerTubeFlexColumn]? = nil,
        thumbnail: InnerTubeMusicThumbnailRendererWrapper? = nil,
        playlistItemData: InnerTubePlaylistItemData? = nil,
        onTap: InnerTubeNavigationEndpoint? = nil,
        navigationEndpoint: InnerTubeNavigationEndpoint? = nil
    ) {
        self.flexColumns = flexColumns
        self.thumbnail = thumbnail
        self.playlistItemData = playlistItemData
        self.onTap = onTap
        self.navigationEndpoint = navigationEndpoint
    }
}

public struct InnerTubeFlexColumn: Codable {
    public let musicResponsiveListItemFlexColumnRenderer: InnerTubeFlexColumnRenderer?

    public init(musicResponsiveListItemFlexColumnRenderer: InnerTubeFlexColumnRenderer? = nil) {
        self.musicResponsiveListItemFlexColumnRenderer = musicResponsiveListItemFlexColumnRenderer
    }
}

public struct InnerTubeFlexColumnRenderer: Codable {
    public let text: InnerTubeRuns?
    public let title: InnerTubeRuns?

    public init(text: InnerTubeRuns? = nil, title: InnerTubeRuns? = nil) {
        self.text = text
        self.title = title
    }

    public var displayText: String {
        if let t = title?.text, !t.isEmpty { return t }
        if let t = text?.text, !t.isEmpty { return t }
        return ""
    }
}

public struct InnerTubePlaylistItemData: Codable {
    public let videoId: String?

    public init(videoId: String? = nil) {
        self.videoId = videoId
    }
}

// MARK: - Search Models

public enum SearchFilter: String, CaseIterable, Codable {
    case all
    case songs
    case albums
    case artists
    case playlists

    public var paramValue: String? {
        switch self {
        case .all: return nil
        case .songs: return "EgWKAQIIAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D"
        case .albums: return "EgWKAQIBAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D"
        case .artists: return "EgWKAQIgAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D"
        case .playlists: return "EgWKAQIoAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D"
        }
    }
}

public struct SearchResultsPayload {
    public let topResult: CatalogCard?
    public let songs: [CatalogTrack]
    public let albums: [CatalogCard]
    public let artists: [CatalogCard]
    public let playlists: [CatalogCard]

    public init(
        topResult: CatalogCard? = nil,
        songs: [CatalogTrack] = [],
        albums: [CatalogCard] = [],
        artists: [CatalogCard] = [],
        playlists: [CatalogCard] = []
    ) {
        self.topResult = topResult
        self.songs = songs
        self.albums = albums
        self.artists = artists
        self.playlists = playlists
    }
}

public typealias SearchResults = SearchResultsPayload

public struct InnerTubeSearchRequest: Codable {
    public let context: InnerTubeContextPayload
    public let query: String
    public let params: String?

    public init(query: String, params: String? = nil, context: InnerTubeContextPayload = InnerTubeContextPayload()) {
        self.context = context
        self.query = query
        self.params = params
    }
}

public struct InnerTubeSearchResponse: Codable {
    public let contents: InnerTubeSearchContents?

    public init(contents: InnerTubeSearchContents? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeSearchContents: Codable {
    public let tabbedSearchResultsRenderer: InnerTubeTabbedSearchResultsRenderer?
    public let sectionListRenderer: InnerTubeSectionListRenderer?

    public init(tabbedSearchResultsRenderer: InnerTubeTabbedSearchResultsRenderer? = nil, sectionListRenderer: InnerTubeSectionListRenderer? = nil) {
        self.tabbedSearchResultsRenderer = tabbedSearchResultsRenderer
        self.sectionListRenderer = sectionListRenderer
    }
}

public struct InnerTubeTabbedSearchResultsRenderer: Codable {
    public let tabs: [InnerTubeTab]?

    public init(tabs: [InnerTubeTab]? = nil) {
        self.tabs = tabs
    }
}

public struct InnerTubeMusicCardShelfRenderer: Codable {
    public let title: InnerTubeRuns?
    public let subtitle: InnerTubeRuns?
    public let thumbnail: InnerTubeMusicThumbnailRendererWrapper?
    public let onTap: InnerTubeNavigationEndpoint?
    public let header: InnerTubeCarouselHeader?

    public init(
        title: InnerTubeRuns? = nil,
        subtitle: InnerTubeRuns? = nil,
        thumbnail: InnerTubeMusicThumbnailRendererWrapper? = nil,
        onTap: InnerTubeNavigationEndpoint? = nil,
        header: InnerTubeCarouselHeader? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.thumbnail = thumbnail
        self.onTap = onTap
        self.header = header
    }
}

// MARK: - Autocomplete Suggestions

public struct InnerTubeSuggestionsRequest: Codable {
    public let context: InnerTubeContextPayload
    public let input: String

    public init(input: String, context: InnerTubeContextPayload = InnerTubeContextPayload()) {
        self.context = context
        self.input = input
    }
}

public struct InnerTubeSuggestionsResponse: Codable {
    public let contents: [InnerTubeSuggestionSection]?

    public init(contents: [InnerTubeSuggestionSection]? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeSuggestionSection: Codable {
    public let searchSuggestionsSectionRenderer: InnerTubeSearchSuggestionsSectionRenderer?

    public init(searchSuggestionsSectionRenderer: InnerTubeSearchSuggestionsSectionRenderer? = nil) {
        self.searchSuggestionsSectionRenderer = searchSuggestionsSectionRenderer
    }
}

public struct InnerTubeSearchSuggestionsSectionRenderer: Codable {
    public let contents: [InnerTubeSuggestionItem]?

    public init(contents: [InnerTubeSuggestionItem]? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeSuggestionItem: Codable {
    public let searchSuggestionRenderer: InnerTubeSearchSuggestionRenderer?

    public init(searchSuggestionRenderer: InnerTubeSearchSuggestionRenderer? = nil) {
        self.searchSuggestionRenderer = searchSuggestionRenderer
    }
}

public struct InnerTubeSearchSuggestionRenderer: Codable {
    public let suggestion: InnerTubeRuns?

    public init(suggestion: InnerTubeRuns? = nil) {
        self.suggestion = suggestion
    }
}

// MARK: - Watch Next & Queue Models

public struct PlaybackQueuePayload {
    public let queue: [CatalogTrack]
    public let lyricsBrowseId: String?
    public let currentVideoId: String

    public init(queue: [CatalogTrack], lyricsBrowseId: String? = nil, currentVideoId: String = "") {
        self.queue = queue
        self.lyricsBrowseId = lyricsBrowseId
        self.currentVideoId = currentVideoId
    }
}

public typealias NextResult = PlaybackQueuePayload

public struct InnerTubeNextRequest: Codable {
    public let context: InnerTubeContextPayload
    public let videoId: String?
    public let playlistId: String?

    public init(videoId: String? = nil, playlistId: String? = nil, context: InnerTubeContextPayload = InnerTubeContextPayload()) {
        self.context = context
        self.videoId = videoId
        self.playlistId = playlistId
    }
}

public struct InnerTubeNextResponse: Codable {
    public let contents: InnerTubeNextContents?

    public init(contents: InnerTubeNextContents? = nil) {
        self.contents = contents
    }
}

public struct InnerTubeNextContents: Codable {
    public let singleColumnMusicWatchNextResultsRenderer: InnerTubeSingleColumnMusicWatchNextResultsRenderer?

    public init(singleColumnMusicWatchNextResultsRenderer: InnerTubeSingleColumnMusicWatchNextResultsRenderer? = nil) {
        self.singleColumnMusicWatchNextResultsRenderer = singleColumnMusicWatchNextResultsRenderer
    }
}

public struct InnerTubeSingleColumnMusicWatchNextResultsRenderer: Codable {
    public let tabbedRenderer: InnerTubeWatchNextTabbedRenderer?

    public init(tabbedRenderer: InnerTubeWatchNextTabbedRenderer? = nil) {
        self.tabbedRenderer = tabbedRenderer
    }
}

public struct InnerTubeWatchNextTabbedRenderer: Codable {
    public let watchNextTabbedResultsRenderer: InnerTubeWatchNextTabbedResultsRenderer?

    public init(watchNextTabbedResultsRenderer: InnerTubeWatchNextTabbedResultsRenderer? = nil) {
        self.watchNextTabbedResultsRenderer = watchNextTabbedResultsRenderer
    }
}

public struct InnerTubeWatchNextTabbedResultsRenderer: Codable {
    public let tabs: [InnerTubeWatchNextTab]?

    public init(tabs: [InnerTubeWatchNextTab]? = nil) {
        self.tabs = tabs
    }
}

public struct InnerTubeWatchNextTab: Codable {
    public let tabRenderer: InnerTubeTabRenderer?

    public init(tabRenderer: InnerTubeTabRenderer? = nil) {
        self.tabRenderer = tabRenderer
    }
}

public struct InnerTubeMusicQueueRenderer: Codable {
    public let content: InnerTubeQueueContent?

    public init(content: InnerTubeQueueContent? = nil) {
        self.content = content
    }
}

public struct InnerTubeQueueContent: Codable {
    public let playlistPanelRenderer: InnerTubePlaylistPanelRenderer?

    public init(playlistPanelRenderer: InnerTubePlaylistPanelRenderer? = nil) {
        self.playlistPanelRenderer = playlistPanelRenderer
    }
}

public struct InnerTubePlaylistPanelRenderer: Codable {
    public let contents: [InnerTubePlaylistPanelItem]?

    public init(contents: [InnerTubePlaylistPanelItem]? = nil) {
        self.contents = contents
    }
}

public struct InnerTubePlaylistPanelItem: Codable {
    public let playlistPanelVideoRenderer: InnerTubePlaylistPanelVideoRenderer?

    public init(playlistPanelVideoRenderer: InnerTubePlaylistPanelVideoRenderer? = nil) {
        self.playlistPanelVideoRenderer = playlistPanelVideoRenderer
    }
}

public struct InnerTubePlaylistPanelVideoRenderer: Codable {
    public let title: InnerTubeRuns?
    public let longBylineText: InnerTubeRuns?
    public let shortBylineText: InnerTubeRuns?
    public let lengthText: InnerTubeRuns?
    public let thumbnail: InnerTubeThumbnails?
    public let videoId: String?
    public let selected: Bool?

    public init(
        title: InnerTubeRuns? = nil,
        longBylineText: InnerTubeRuns? = nil,
        shortBylineText: InnerTubeRuns? = nil,
        lengthText: InnerTubeRuns? = nil,
        thumbnail: InnerTubeThumbnails? = nil,
        videoId: String? = nil,
        selected: Bool? = nil
    ) {
        self.title = title
        self.longBylineText = longBylineText
        self.shortBylineText = shortBylineText
        self.lengthText = lengthText
        self.thumbnail = thumbnail
        self.videoId = videoId
        self.selected = selected
    }
}

// MARK: - Player Models

public struct InnerTubePlayerRequest: Codable {
    public let context: InnerTubeContextPayload
    public let videoId: String

    public init(videoId: String, context: InnerTubeContextPayload = InnerTubeContextPayload()) {
        self.context = context
        self.videoId = videoId
    }
}

public struct InnerTubePlayerResponse: Codable {
    public let videoDetails: InnerTubeVideoDetails?
    public let playabilityStatus: InnerTubePlayabilityStatus?

    public init(videoDetails: InnerTubeVideoDetails? = nil, playabilityStatus: InnerTubePlayabilityStatus? = nil) {
        self.videoDetails = videoDetails
        self.playabilityStatus = playabilityStatus
    }
}

public struct InnerTubeVideoDetails: Codable {
    public let videoId: String?
    public let title: String?
    public let lengthSeconds: String?
    public let author: String?
    public let thumbnail: InnerTubeThumbnails?

    public init(videoId: String? = nil, title: String? = nil, lengthSeconds: String? = nil, author: String? = nil, thumbnail: InnerTubeThumbnails? = nil) {
        self.videoId = videoId
        self.title = title
        self.lengthSeconds = lengthSeconds
        self.author = author
        self.thumbnail = thumbnail
    }
}

public struct InnerTubePlayabilityStatus: Codable {
    public let status: String?
    public let reason: String?

    public init(status: String? = nil, reason: String? = nil) {
        self.status = status
        self.reason = reason
    }
}

// MARK: - Lyrics Models

public struct InnerTubeMusicDescriptionShelfRenderer: Codable {
    public let description: InnerTubeRuns?
    public let footer: InnerTubeRuns?

    public init(description: InnerTubeRuns? = nil, footer: InnerTubeRuns? = nil) {
        self.description = description
        self.footer = footer
    }
}

// MARK: - Resilient Parsers

public enum InnerTubeHomeParser {
    public static func parse(data: Data) throws -> (shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard]) {
        let response = try JSONDecoder().decode(InnerTubeBrowseResponse.self, from: data)
        return parse(response: response)
    }

    public static func parse(response: InnerTubeBrowseResponse) -> (shelves: [CatalogShelf], trendingTracks: [CatalogTrack], quickPicks: [CatalogCard]) {
        var shelves: [CatalogShelf] = []
        var trendingTracks: [CatalogTrack] = []
        var quickPicks: [CatalogCard] = []

        var sectionList: InnerTubeSectionListRenderer? = response.contents?.sectionListRenderer
        if sectionList == nil, let tabs = response.contents?.singleColumnBrowseResultsRenderer?.tabs {
            for tab in tabs {
                if let sec = tab.tabRenderer?.content?.sectionListRenderer {
                    sectionList = sec
                    break
                }
            }
        }

        guard let sections = sectionList?.contents else {
            return (shelves, trendingTracks, quickPicks)
        }

        for section in sections {
            // Case 1: Carousel Shelf
            if let carousel = section.musicCarouselShelfRenderer {
                let title = carousel.header?.musicCarouselShelfBasicHeaderRenderer?.title?.text ?? ""
                let subtitle = carousel.header?.musicCarouselShelfBasicHeaderRenderer?.strapline?.text
                var cards: [CatalogCard] = []

                if let items = carousel.contents {
                    for item in items {
                        if let twoRow = item.musicTwoRowItemRenderer {
                            let cardTitle = twoRow.title?.text ?? ""
                            let cardSubtitle = twoRow.subtitle?.text ?? ""
                            let artwork = twoRow.thumbnailRenderer?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                            let videoId = twoRow.navigationEndpoint?.watchEndpoint?.videoId ?? ""
                            let card = CatalogCard(
                                title: cardTitle,
                                subtitle: cardSubtitle,
                                artworkUrl: artwork,
                                videoId: videoId
                            )
                            cards.append(card)
                        } else if let listItem = item.musicResponsiveListItemRenderer {
                            let titleText = listItem.flexColumns?.first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                            let subtitleText = listItem.flexColumns?.dropFirst().first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                            let artwork = listItem.thumbnail?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                            let videoId = listItem.playlistItemData?.videoId ?? listItem.onTap?.watchEndpoint?.videoId ?? listItem.navigationEndpoint?.watchEndpoint?.videoId ?? ""
                            let card = CatalogCard(
                                title: titleText,
                                subtitle: subtitleText,
                                artworkUrl: artwork,
                                videoId: videoId
                            )
                            cards.append(card)
                        }
                    }
                }

                if !cards.isEmpty {
                    let shelf = CatalogShelf(title: title.isEmpty ? "Featured" : title, subtitle: subtitle, cards: cards)
                    shelves.append(shelf)

                    let lowerTitle = title.lowercased()
                    if lowerTitle.contains("quick pick") || lowerTitle.contains("listen again") || lowerTitle.contains("start radio") {
                        quickPicks.append(contentsOf: cards)
                    }
                }
            }

            // Case 2: Music Shelf (often song lists)
            if let musicShelf = section.musicShelfRenderer {
                let title = musicShelf.title?.text ?? ""
                var shelfCards: [CatalogCard] = []

                if let items = musicShelf.contents {
                    for item in items {
                        if let listItem = item.musicResponsiveListItemRenderer {
                            let titleText = listItem.flexColumns?.first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                            let secondCol = listItem.flexColumns?.dropFirst().first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                            let durationCol = (listItem.flexColumns?.count ?? 0) > 2 ? listItem.flexColumns?[2].musicResponsiveListItemFlexColumnRenderer?.displayText ?? "3:30" : "3:30"
                            let artwork = listItem.thumbnail?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                            let videoId = listItem.playlistItemData?.videoId ?? listItem.onTap?.watchEndpoint?.videoId ?? listItem.navigationEndpoint?.watchEndpoint?.videoId ?? ""

                            let track = CatalogTrack(
                                title: titleText,
                                artist: secondCol,
                                duration: durationCol,
                                artworkUrl: artwork,
                                videoId: videoId
                            )
                            trendingTracks.append(track)

                            let card = CatalogCard(
                                title: titleText,
                                subtitle: secondCol,
                                artworkUrl: artwork,
                                videoId: videoId
                            )
                            shelfCards.append(card)
                        }
                    }
                }

                if !shelfCards.isEmpty {
                    shelves.append(CatalogShelf(title: title.isEmpty ? "Songs" : title, cards: shelfCards))
                }
            }
        }

        return (shelves, trendingTracks, quickPicks)
    }
}

public enum InnerTubeSearchParser {
    public static func parse(data: Data) throws -> SearchResultsPayload {
        let response = try JSONDecoder().decode(InnerTubeSearchResponse.self, from: data)
        return parse(response: response)
    }

    public static func parse(response: InnerTubeSearchResponse) -> SearchResultsPayload {
        var topResult: CatalogCard? = nil
        var songs: [CatalogTrack] = []
        var albums: [CatalogCard] = []
        var artists: [CatalogCard] = []
        var playlists: [CatalogCard] = []

        var sections: [InnerTubeSectionContent] = []
        if let s = response.contents?.sectionListRenderer?.contents {
            sections = s
        } else if let tabs = response.contents?.tabbedSearchResultsRenderer?.tabs {
            for tab in tabs {
                if let s = tab.tabRenderer?.content?.sectionListRenderer?.contents {
                    sections.append(contentsOf: s)
                }
            }
        }

        for section in sections {
            // Top result card shelf
            if let cardShelf = section.musicCardShelfRenderer {
                let title = cardShelf.title?.text ?? ""
                let subtitle = cardShelf.subtitle?.text ?? ""
                let artwork = cardShelf.thumbnail?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                let videoId = cardShelf.onTap?.watchEndpoint?.videoId ?? ""
                topResult = CatalogCard(
                    title: title,
                    subtitle: subtitle,
                    artworkUrl: artwork,
                    videoId: videoId,
                    badge: "Top Result"
                )
            }

            // Music Shelf (Songs / Albums / Artists / Playlists)
            if let shelf = section.musicShelfRenderer {
                let shelfTitle = shelf.title?.text.lowercased() ?? ""
                guard let items = shelf.contents else { continue }

                for item in items {
                    guard let listItem = item.musicResponsiveListItemRenderer else { continue }
                    let title = listItem.flexColumns?.first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                    let subtitle = listItem.flexColumns?.dropFirst().first?.musicResponsiveListItemFlexColumnRenderer?.displayText ?? ""
                    let artwork = listItem.thumbnail?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                    let videoId = listItem.playlistItemData?.videoId ?? listItem.onTap?.watchEndpoint?.videoId ?? listItem.navigationEndpoint?.watchEndpoint?.videoId ?? ""
                    let duration = (listItem.flexColumns?.count ?? 0) > 2 ? listItem.flexColumns?[2].musicResponsiveListItemFlexColumnRenderer?.displayText ?? "3:30" : "3:30"

                    if shelfTitle.contains("song") || shelfTitle.contains("track") {
                        songs.append(CatalogTrack(title: title, artist: subtitle, duration: duration, artworkUrl: artwork, videoId: videoId))
                    } else if shelfTitle.contains("album") {
                        albums.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Album"))
                    } else if shelfTitle.contains("artist") {
                        artists.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Artist"))
                    } else if shelfTitle.contains("playlist") || shelfTitle.contains("community") {
                        playlists.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Playlist"))
                    } else {
                        songs.append(CatalogTrack(title: title, artist: subtitle, duration: duration, artworkUrl: artwork, videoId: videoId))
                    }
                }
            }

            // Carousel Shelf (Albums, Artists, Playlists)
            if let carousel = section.musicCarouselShelfRenderer {
                let carouselTitle = carousel.header?.musicCarouselShelfBasicHeaderRenderer?.title?.text.lowercased() ?? ""
                guard let items = carousel.contents else { continue }

                for item in items {
                    if let twoRow = item.musicTwoRowItemRenderer {
                        let title = twoRow.title?.text ?? ""
                        let subtitle = twoRow.subtitle?.text ?? ""
                        let artwork = twoRow.thumbnailRenderer?.musicThumbnailRenderer?.thumbnail?.bestUrl ?? ""
                        let videoId = twoRow.navigationEndpoint?.watchEndpoint?.videoId ?? ""

                        if carouselTitle.contains("album") {
                            albums.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Album"))
                        } else if carouselTitle.contains("artist") {
                            artists.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Artist"))
                        } else if carouselTitle.contains("playlist") {
                            playlists.append(CatalogCard(title: title, subtitle: subtitle, artworkUrl: artwork, videoId: videoId, badge: "Playlist"))
                        }
                    }
                }
            }
        }

        if topResult == nil, let firstSong = songs.first {
            topResult = CatalogCard(
                title: firstSong.title,
                subtitle: firstSong.artist,
                artworkUrl: firstSong.artworkUrl,
                videoId: firstSong.videoId,
                badge: "Top Result"
            )
        }

        return SearchResultsPayload(
            topResult: topResult,
            songs: songs,
            albums: albums,
            artists: artists,
            playlists: playlists
        )
    }
}

public enum InnerTubeSuggestionsParser {
    public static func parse(data: Data) throws -> [String] {
        let response = try JSONDecoder().decode(InnerTubeSuggestionsResponse.self, from: data)
        return parse(response: response)
    }

    public static func parse(response: InnerTubeSuggestionsResponse) -> [String] {
        var results: [String] = []
        guard let sections = response.contents else { return results }
        for section in sections {
            guard let items = section.searchSuggestionsSectionRenderer?.contents else { continue }
            for item in items {
                if let text = item.searchSuggestionRenderer?.suggestion?.text, !text.isEmpty {
                    results.append(text)
                }
            }
        }
        return results
    }
}

public enum InnerTubeNextQueueParser {
    public static func parse(data: Data) throws -> PlaybackQueuePayload {
        let response = try JSONDecoder().decode(InnerTubeNextResponse.self, from: data)
        return parse(response: response)
    }

    public static func parse(response: InnerTubeNextResponse) -> PlaybackQueuePayload {
        var queue: [CatalogTrack] = []
        var lyricsBrowseId: String? = nil
        var currentVideoId: String = ""

        guard let tabs = response.contents?.singleColumnMusicWatchNextResultsRenderer?.tabbedRenderer?.watchNextTabbedResultsRenderer?.tabs else {
            return PlaybackQueuePayload(queue: queue, lyricsBrowseId: lyricsBrowseId, currentVideoId: currentVideoId)
        }

        for tab in tabs {
            let tabRenderer = tab.tabRenderer
            let title = tabRenderer?.title?.lowercased() ?? ""

            if title.contains("lyric") {
                lyricsBrowseId = tabRenderer?.endpoint?.browseEndpoint?.browseId
            }

            if let panel = tabRenderer?.content?.musicQueueRenderer?.content?.playlistPanelRenderer {
                if let items = panel.contents {
                    for item in items {
                        guard let video = item.playlistPanelVideoRenderer else { continue }
                        let vId = video.videoId ?? ""
                        if video.selected == true && currentVideoId.isEmpty {
                            currentVideoId = vId
                        }
                        let trackTitle = video.title?.text ?? ""
                        let artist = video.longBylineText?.text ?? video.shortBylineText?.text ?? ""
                        let duration = video.lengthText?.text ?? "3:30"
                        let artwork = video.thumbnail?.bestUrl ?? ""

                        let track = CatalogTrack(
                            title: trackTitle,
                            artist: artist,
                            duration: duration,
                            artworkUrl: artwork,
                            videoId: vId
                        )
                        queue.append(track)
                    }
                }
            }
        }

        return PlaybackQueuePayload(queue: queue, lyricsBrowseId: lyricsBrowseId, currentVideoId: currentVideoId)
    }
}

public enum InnerTubeLyricsParser {
    public static func parse(data: Data) throws -> [LyricLine] {
        let response = try JSONDecoder().decode(InnerTubeBrowseResponse.self, from: data)
        return parse(response: response)
    }

    public static func parse(response: InnerTubeBrowseResponse) -> [LyricLine] {
        var lines: [LyricLine] = []

        var sections: [InnerTubeSectionContent] = []
        if let s = response.contents?.sectionListRenderer?.contents {
            sections = s
        } else if let tabs = response.contents?.singleColumnBrowseResultsRenderer?.tabs {
            for tab in tabs {
                if let s = tab.tabRenderer?.content?.sectionListRenderer?.contents {
                    sections.append(contentsOf: s)
                }
            }
        }

        for section in sections {
            if let descShelf = section.musicDescriptionShelfRenderer {
                let description = descShelf.description?.text ?? ""
                if !description.isEmpty {
                    lines = parseLyricsText(description)
                    break
                }
            }
        }

        return lines
    }

    public static func parseLyricsText(_ text: String) -> [LyricLine] {
        if text.contains("[") && text.contains("]") {
            let lrcLines = LyricsManager.parseLRC(text)
            if !lrcLines.isEmpty {
                return lrcLines
            }
        }

        let rawLines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var result: [LyricLine] = []
        var currentTime: TimeInterval = 0.0
        for line in rawLines {
            result.append(LyricLine(startTime: currentTime, text: line))
            currentTime += 4.0
        }
        return result
    }
}
