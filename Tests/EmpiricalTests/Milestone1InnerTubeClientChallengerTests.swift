import Foundation
import AppKit
import WebKit
import CryptoKit
import YouTubeMusicNative

// MARK: - Mock URL Protocol for YTMusicClient Error & Response Testing

final class InnerTubeMockURLProtocol: URLProtocol {
    static var mockHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        guard let handler = InnerTubeMockURLProtocol.mockHandler else {
            client?.urlProtocol(self, didFailWithError: NSError(domain: "MockError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No mock handler installed"]))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Challenger Test Harness

@main
struct Milestone1InnerTubeClientChallengerTests {
    static var totalAssertions = 0
    static var passedAssertions = 0

    static func assert(_ condition: Bool, _ message: String) {
        totalAssertions += 1
        if condition {
            passedAssertions += 1
            print("  ✓ \(message)")
        } else {
            print("  ✗ FAIL: \(message)")
            exit(1)
        }
    }

    static func assertEqual<T: Equatable>(_ actual: T, _ expected: T, _ message: String) {
        totalAssertions += 1
        if actual == expected {
            passedAssertions += 1
            print("  ✓ \(message) -> \(actual)")
        } else {
            print("  ✗ FAIL: \(message) (expected \(expected), got \(actual))")
            exit(1)
        }
    }

    static func main() {
        print("=================================================================")
        print("RUNNING MILESTONE 1 CHALLENGER: INNERTUBE & AUTH STRESS HARNESS")
        print("=================================================================")

        testSAPISIDHASHTestVectors()
        testCookieSyncManagerAuthAndFiltering()
        testCookieSyncManagerConcurrency()
        testInnerTubeHomePolymorphicDecoding()
        testInnerTubeSearchPolymorphicDecoding()
        testInnerTubeSuggestionsParsing()
        testInnerTubeNextQueueParsing()
        testInnerTubeLyricsParsing()
        testYTMusicClientURLAndHeaderBuilding()
        testYTMusicClientErrorMappingAndMocking()
        testYTMusicClientLyricsResolutionHierarchy()

        print("\n=================================================================")
        print("MILESTONE 1 CHALLENGE SUITE COMPLETE: \(passedAssertions)/\(totalAssertions) Assertions Passed (100%)")
        print("=================================================================")
    }

    // MARK: - 1. SAPISIDHASH Calculation & Cryptographic Test Vectors
    static func testSAPISIDHASHTestVectors() {
        print("\n[Group 1] SAPISIDHASH Cryptographic Test Vectors")

        // Vector 1: Standard timestamp & basic alphanumeric sapisid
        let h1 = CookieSyncManager.computeSAPISIDHash(
            sapisid: "test_sapisid_value",
            timestamp: 1700000000,
            origin: "https://music.youtube.com"
        )
        assertEqual(h1, "SAPISIDHASH 1700000000_03ec2c2bc483b1a755a1be799a9dde00f8482477", "Test Vector 1 (Epoch 1.7B)")

        // Vector 2: Timestamp 0 (Unix epoch start)
        let h2 = CookieSyncManager.computeSAPISIDHash(
            sapisid: "ABCXYZ123",
            timestamp: 0,
            origin: "https://music.youtube.com"
        )
        assertEqual(h2, "SAPISIDHASH 0_dbe46776c1e5d8da5f12d1068c68e11a54824040", "Test Vector 2 (Epoch 0)")

        // Vector 3: 32-bit signed integer boundary (Year 2038) + special characters
        let h3 = CookieSyncManager.computeSAPISIDHash(
            sapisid: "cookie_secret_with_special!@#$%",
            timestamp: 2147483647,
            origin: "https://music.youtube.com"
        )
        assertEqual(h3, "SAPISIDHASH 2147483647_1ca83a92fd342741ca09c551965c9748faa48801", "Test Vector 3 (Y2038 + symbols)")

        // Vector 4: Unicode characters in cookie token
        let h4 = CookieSyncManager.computeSAPISIDHash(
            sapisid: "🔥unicode_cookie_テスト",
            timestamp: 1730822400,
            origin: "https://music.youtube.com"
        )
        assertEqual(h4, "SAPISIDHASH 1730822400_c0724cea476c692a0a25630b6e0251a120bbfe76", "Test Vector 4 (Unicode emoji & CJK)")

        // Vector 5: Custom Origin
        let h5 = CookieSyncManager.computeSAPISIDHash(
            sapisid: "alt_sapisid_token",
            timestamp: 1600000000,
            origin: "https://www.youtube.com"
        )
        assertEqual(h5, "SAPISIDHASH 1600000000_d5d9228d2cc3b8e1edfc46b6afdc3eb59354d711", "Test Vector 5 (Alternative origin)")

        // Format invariants: Header starts with 'SAPISIDHASH ', contains an underscore separating timestamp and 40-char hex digest
        let parts = h1.components(separatedBy: " ")
        assert(parts.count == 2, "Header format contains single space separation")
        assertEqual(parts[0], "SAPISIDHASH", "Header scheme prefix is SAPISIDHASH")
        let tokenParts = parts[1].components(separatedBy: "_")
        assert(tokenParts.count == 2, "Token contains timestamp and digest separated by underscore")
        assertEqual(tokenParts[0], "1700000000", "Timestamp is preserved exactly")
        assertEqual(tokenParts[1].count, 40, "SHA-1 hex digest is exactly 40 hex characters")
    }

    // MARK: - 2. CookieSyncManager Authentication & Domain Filtering
    static func testCookieSyncManagerAuthAndFiltering() {
        print("\n[Group 2] CookieSyncManager Authentication & Domain Filtering")

        let manager = CookieSyncManager.shared

        // Test with empty cookies: Unauthenticated
        manager.setCookiesForTesting([])
        let unauthHeader = manager.authorizationHeader(timestamp: 1700000000)
        assert(unauthHeader == nil, "authorizationHeader returns nil when no cookies are cached")
        let emptyCookieString = manager.cookieHeaderString()
        assertEqual(emptyCookieString, "", "cookieHeaderString is empty when no cookies exist")

        // Test with irrelevant non-Google/YouTube domains: Must be filtered out
        let spamCookie1 = HTTPCookie(properties: [
            .domain: "evil-tracker.com",
            .path: "/",
            .name: "SAPISID",
            .value: "malicious_token"
        ])!
        let spamCookie2 = HTTPCookie(properties: [
            .domain: "example.org",
            .path: "/",
            .name: "LOGIN_INFO",
            .value: "tracker_info"
        ])!
        manager.setCookiesForTesting([spamCookie1, spamCookie2])
        assert(manager.authorizationHeader() == nil, "Third-party domains are rejected and don't authenticate")
        assertEqual(manager.cookieHeaderString(), "", "Third-party domains omitted from cookieHeaderString")

        // Test with valid YouTube/Google cookies
        let sapisidCookie = HTTPCookie(properties: [
            .domain: ".youtube.com",
            .path: "/",
            .name: "SAPISID",
            .value: "valid_sapisid_12345"
        ])!
        let ssidCookie = HTTPCookie(properties: [
            .domain: ".google.com",
            .path: "/",
            .name: "SSID",
            .value: "ssid_abcde"
        ])!
        manager.setCookiesForTesting([sapisidCookie, ssidCookie])

        let authHeader = manager.authorizationHeader(timestamp: 1700000000)
        assert(authHeader != nil, "authorizationHeader is non-nil with valid SAPISID")
        assert(authHeader!.contains("1700000000_"), "authorizationHeader contains specified timestamp")

        let cookieString = manager.cookieHeaderString()
        assert(cookieString.contains("SAPISID=valid_sapisid_12345"), "cookieHeaderString contains SAPISID")
        assert(cookieString.contains("SSID=ssid_abcde"), "cookieHeaderString contains SSID")
        assert(cookieString.contains("; "), "cookieHeaderString separates cookies with semicolon and space")

        // Test fallback to __Secure-3PAPISID when SAPISID is empty
        let emptySapisid = HTTPCookie(properties: [
            .domain: ".youtube.com",
            .path: "/",
            .name: "SAPISID",
            .value: ""
        ])!
        let secure3papisid = HTTPCookie(properties: [
            .domain: ".youtube.com",
            .path: "/",
            .name: "__Secure-3PAPISID",
            .value: "fallback_3papisid_token"
        ])!
        manager.setCookiesForTesting([emptySapisid, secure3papisid])
        let fallbackAuth = manager.authorizationHeader(timestamp: 1700000000)
        assert(fallbackAuth != nil, "authorizationHeader falls back to non-empty __Secure-3PAPISID")
        let expectedFallback = CookieSyncManager.computeSAPISIDHash(sapisid: "fallback_3papisid_token", timestamp: 1700000000)
        assertEqual(fallbackAuth, expectedFallback, "Fallback auth header computes correct digest for __Secure-3PAPISID")
    }

    // MARK: - 3. CookieSyncManager Concurrency & Lock Stress
    static func testCookieSyncManagerConcurrency() {
        print("\n[Group 3] CookieSyncManager Concurrency & Thread-Safety Stress")

        let manager = CookieSyncManager.shared
        let iterations = 1000
        let group = DispatchGroup()
        let queue = DispatchQueue(label: "test.cookiesync.concurrency", attributes: .concurrent)

        for i in 0..<iterations {
            group.enter()
            queue.async {
                if i % 10 == 0 {
                    let testCookie = HTTPCookie(properties: [
                        .domain: ".youtube.com",
                        .path: "/",
                        .name: "SAPISID",
                        .value: "token_\(i)"
                    ])!
                    manager.setCookiesForTesting([testCookie])
                } else if i % 2 == 0 {
                    _ = manager.authorizationHeader(timestamp: 1700000000 + i)
                } else {
                    _ = manager.cookieHeaderString()
                }
                group.leave()
            }
        }

        let waitResult = group.wait(timeout: .now() + 5.0)
        assert(waitResult == .success, "1,000 concurrent CookieSyncManager operations completed without deadlock or crash")
    }

    // MARK: - 4. InnerTubeHomeParser Polymorphic Stress
    static func testInnerTubeHomePolymorphicDecoding() {
        print("\n[Group 4] InnerTubeHomeParser Polymorphic & Corrupted Payload Stress")

        // 4.1 Corrupted non-JSON data must throw decoding error
        let corruptedData = Data("malformed JSON payload {{{".utf8)
        do {
            _ = try InnerTubeHomeParser.parse(data: corruptedData)
            assert(false, "Corrupted JSON should throw decoding error")
        } catch {
            assert(true, "Corrupted JSON successfully threw decoding error -> \(error.localizedDescription)")
        }

        // 4.2 Empty JSON dictionary `{}`: Must parse cleanly into empty shelves without crashing
        let emptyJsonData = Data("{}".utf8)
        do {
            let (shelves, trending, quickPicks) = try InnerTubeHomeParser.parse(data: emptyJsonData)
            assertEqual(shelves.count, 0, "Empty JSON produces 0 shelves")
            assertEqual(trending.count, 0, "Empty JSON produces 0 trending tracks")
            assertEqual(quickPicks.count, 0, "Empty JSON produces 0 quick picks")
        } catch {
            assert(false, "Empty JSON should not throw: \(error)")
        }

        // 4.3 Deeply nested polymorphic browse payload with mixed carousel and music shelves
        let polymorphicBrowseJSON = """
        {
            "contents": {
                "singleColumnBrowseResultsRenderer": {
                    "tabs": [
                        {
                            "tabRenderer": {
                                "title": "Home",
                                "content": {
                                    "sectionListRenderer": {
                                        "contents": [
                                            {
                                                "musicCarouselShelfRenderer": {
                                                    "header": {
                                                        "musicCarouselShelfBasicHeaderRenderer": {
                                                            "title": { "runs": [{ "text": "Quick picks" }] },
                                                            "strapline": { "runs": [{ "text": "START RADIO" }] }
                                                        }
                                                    },
                                                    "contents": [
                                                        {
                                                            "musicTwoRowItemRenderer": {
                                                                "title": { "runs": [{ "text": "Midnight City" }] },
                                                                "subtitle": { "runs": [{ "text": "M83" }] },
                                                                "thumbnailRenderer": {
                                                                    "musicThumbnailRenderer": {
                                                                        "thumbnail": {
                                                                            "thumbnails": [
                                                                                { "url": "https://i.ytimg.com/vi/1/small.jpg", "width": 60, "height": 60 },
                                                                                { "url": "https://i.ytimg.com/vi/1/hq.jpg", "width": 544, "height": 544 }
                                                                            ]
                                                                        }
                                                                    }
                                                                },
                                                                "navigationEndpoint": {
                                                                    "watchEndpoint": { "videoId": "dxb0mFhGkio" }
                                                                }
                                                            }
                                                        },
                                                        {
                                                            "musicResponsiveListItemRenderer": {
                                                                "flexColumns": [
                                                                    {
                                                                        "musicResponsiveListItemFlexColumnRenderer": {
                                                                            "text": { "runs": [{ "text": "Starboy" }] }
                                                                        }
                                                                    },
                                                                    {
                                                                        "musicResponsiveListItemFlexColumnRenderer": {
                                                                            "text": { "runs": [{ "text": "The Weeknd" }] }
                                                                        }
                                                                    }
                                                                ],
                                                                "playlistItemData": { "videoId": "34Na4j8AVgA" }
                                                            }
                                                        }
                                                    ]
                                                }
                                            },
                                            {
                                                "musicShelfRenderer": {
                                                    "title": { "runs": [{ "text": "Trending Songs" }] },
                                                    "contents": [
                                                        {
                                                            "musicResponsiveListItemRenderer": {
                                                                "flexColumns": [
                                                                    {
                                                                        "musicResponsiveListItemFlexColumnRenderer": {
                                                                            "title": { "runs": [{ "text": "Flowers" }] }
                                                                        }
                                                                    },
                                                                    {
                                                                        "musicResponsiveListItemFlexColumnRenderer": {
                                                                            "text": { "runs": [{ "text": "Miley Cyrus" }] }
                                                                        }
                                                                    },
                                                                    {
                                                                        "musicResponsiveListItemFlexColumnRenderer": {
                                                                            "text": { "runs": [{ "text": "3:20" }] }
                                                                        }
                                                                    }
                                                                ],
                                                                "playlistItemData": { "videoId": "G7KNmW9a75Y" }
                                                            }
                                                        }
                                                    ]
                                                }
                                            }
                                        ]
                                    }
                                }
                            }
                        }
                    ]
                }
            }
        }
        """

        let browseData = Data(polymorphicBrowseJSON.utf8)
        do {
            let (shelves, trending, quickPicks) = try InnerTubeHomeParser.parse(data: browseData)
            assertEqual(shelves.count, 2, "Decoded 2 shelves (Carousel + MusicShelf)")
            assertEqual(shelves[0].title, "Quick picks", "First shelf title matches")
            assertEqual(shelves[0].subtitle, "START RADIO", "First shelf strapline matches")
            assertEqual(shelves[0].cards.count, 2, "First shelf decoded both twoRowItem and responsiveListItem")
            assertEqual(shelves[0].cards[0].title, "Midnight City", "Card 1 title matches")
            assertEqual(shelves[0].cards[0].artworkUrl, "https://i.ytimg.com/vi/1/hq.jpg", "Card 1 picks best thumbnail URL")
            assertEqual(shelves[0].cards[0].videoId, "dxb0mFhGkio", "Card 1 videoId extracted")
            assertEqual(shelves[0].cards[1].title, "Starboy", "Card 2 title extracted from flex column")
            assertEqual(shelves[0].cards[1].videoId, "34Na4j8AVgA", "Card 2 videoId extracted from playlistItemData")

            assertEqual(quickPicks.count, 2, "Quick picks shelf title triggers quickPicks collection")

            assertEqual(trending.count, 1, "Trending songs parsed from musicShelfRenderer")
            assertEqual(trending[0].title, "Flowers", "Trending track title matches")
            assertEqual(trending[0].artist, "Miley Cyrus", "Trending track artist matches")
            assertEqual(trending[0].duration, "3:20", "Trending track duration matches")
            assertEqual(trending[0].videoId, "G7KNmW9a75Y", "Trending track videoId matches")
        } catch {
            assert(false, "Polymorphic browse JSON failed to parse: \(error)")
        }
    }

    // MARK: - 5. InnerTubeSearchParser Polymorphic Stress
    static func testInnerTubeSearchPolymorphicDecoding() {
        print("\n[Group 5] InnerTubeSearchParser Polymorphic & Filter Stress")

        // 5.1 Verify filter param mappings
        assertEqual(SearchFilter.all.paramValue, nil, "SearchFilter.all param is nil")
        assertEqual(SearchFilter.songs.paramValue, "EgWKAQIIAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D", "SearchFilter.songs param matches")
        assertEqual(SearchFilter.albums.paramValue, "EgWKAQIBAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D", "SearchFilter.albums param matches")
        assertEqual(SearchFilter.artists.paramValue, "EgWKAQIgAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D", "SearchFilter.artists param matches")
        assertEqual(SearchFilter.playlists.paramValue, "EgWKAQIoAWoQEAMQBBAJEAoQBRAREBAQFQ%3D%3D", "SearchFilter.playlists param matches")

        // 5.2 Mixed search results with top result card shelf and segmented shelves
        let searchJSON = """
        {
            "contents": {
                "sectionListRenderer": {
                    "contents": [
                        {
                            "musicCardShelfRenderer": {
                                "title": { "runs": [{ "text": "Daft Punk" }] },
                                "subtitle": { "runs": [{ "text": "Artist • 10M Subscribers" }] },
                                "thumbnail": {
                                    "musicThumbnailRenderer": {
                                        "thumbnail": {
                                            "thumbnails": [{ "url": "https://i.ytimg.com/artist/daft_punk.jpg" }]
                                        }
                                    }
                                },
                                "onTap": {
                                    "watchEndpoint": { "videoId": "H5v3k2nn9pc" }
                                }
                            }
                        },
                        {
                            "musicShelfRenderer": {
                                "title": { "runs": [{ "text": "Songs" }] },
                                "contents": [
                                    {
                                        "musicResponsiveListItemRenderer": {
                                            "flexColumns": [
                                                { "musicResponsiveListItemFlexColumnRenderer": { "text": { "runs": [{ "text": "Get Lucky" }] } } },
                                                { "musicResponsiveListItemFlexColumnRenderer": { "text": { "runs": [{ "text": "Daft Punk ft. Pharrell" }] } } },
                                                { "musicResponsiveListItemFlexColumnRenderer": { "text": { "runs": [{ "text": "4:08" }] } } }
                                            ],
                                            "playlistItemData": { "videoId": "5NV6Rdv1a3I" }
                                        }
                                    }
                                ]
                            }
                        },
                        {
                            "musicShelfRenderer": {
                                "title": { "runs": [{ "text": "Albums" }] },
                                "contents": [
                                    {
                                        "musicResponsiveListItemRenderer": {
                                            "flexColumns": [
                                                { "musicResponsiveListItemFlexColumnRenderer": { "text": { "runs": [{ "text": "Random Access Memories" }] } } },
                                                { "musicResponsiveListItemFlexColumnRenderer": { "text": { "runs": [{ "text": "2013" }] } } }
                                            ]
                                        }
                                    }
                                ]
                            }
                        }
                    ]
                }
            }
        }
        """

        let searchData = Data(searchJSON.utf8)
        do {
            let results = try InnerTubeSearchParser.parse(data: searchData)
            assert(results.topResult != nil, "Top result card parsed")
            assertEqual(results.topResult?.title, "Daft Punk", "Top result title matches")
            assertEqual(results.topResult?.badge, "Top Result", "Top result badge matches")
            assertEqual(results.songs.count, 1, "Songs count matches 1")
            assertEqual(results.songs[0].title, "Get Lucky", "Song title matches")
            assertEqual(results.songs[0].duration, "4:08", "Song duration matches")
            assertEqual(results.albums.count, 1, "Albums count matches 1")
            assertEqual(results.albums[0].title, "Random Access Memories", "Album title matches")
            assertEqual(results.albums[0].badge, "Album", "Album badge set correctly")
        } catch {
            assert(false, "Search parsing failed: \(error)")
        }
    }

    // MARK: - 6. InnerTubeSuggestionsParser Stress
    static func testInnerTubeSuggestionsParsing() {
        print("\n[Group 6] InnerTubeSuggestionsParser Autocomplete Stress")

        let suggestionsJSON = """
        {
            "contents": [
                {
                    "searchSuggestionsSectionRenderer": {
                        "contents": [
                            { "searchSuggestionRenderer": { "suggestion": { "runs": [{ "text": "the weeknd" }] } } },
                            { "searchSuggestionRenderer": { "suggestion": { "runs": [{ "text": "the weeknd blinding lights" }] } } },
                            { "searchSuggestionRenderer": { "suggestion": { "runs": [{ "text": "" }] } } },
                            { "searchSuggestionRenderer": {} }
                        ]
                    }
                }
            ]
        }
        """

        let data = Data(suggestionsJSON.utf8)
        do {
            let suggestions = try InnerTubeSuggestionsParser.parse(data: data)
            assertEqual(suggestions.count, 2, "Filtered out empty and missing suggestions")
            assertEqual(suggestions[0], "the weeknd", "Suggestion 1 matches")
            assertEqual(suggestions[1], "the weeknd blinding lights", "Suggestion 2 matches")
        } catch {
            assert(false, "Suggestions parsing failed: \(error)")
        }
    }

    // MARK: - 7. InnerTubeNextQueueParser Stress
    static func testInnerTubeNextQueueParsing() {
        print("\n[Group 7] InnerTubeNextQueueParser Watch Next & Lyrics BrowseId Stress")

        let nextJSON = """
        {
            "contents": {
                "singleColumnMusicWatchNextResultsRenderer": {
                    "tabbedRenderer": {
                        "watchNextTabbedResultsRenderer": {
                            "tabs": [
                                {
                                    "tabRenderer": {
                                        "title": "Up Next",
                                        "content": {
                                            "musicQueueRenderer": {
                                                "content": {
                                                    "playlistPanelRenderer": {
                                                        "contents": [
                                                            {
                                                                "playlistPanelVideoRenderer": {
                                                                    "title": { "runs": [{ "text": "Track 1" }] },
                                                                    "longBylineText": { "runs": [{ "text": "Artist 1" }] },
                                                                    "lengthText": { "runs": [{ "text": "3:45" }] },
                                                                    "videoId": "vid_001",
                                                                    "selected": true
                                                                }
                                                            },
                                                            {
                                                                "playlistPanelVideoRenderer": {
                                                                    "title": { "runs": [{ "text": "Track 2" }] },
                                                                    "shortBylineText": { "runs": [{ "text": "Artist 2" }] },
                                                                    "lengthText": { "runs": [{ "text": "4:12" }] },
                                                                    "videoId": "vid_002",
                                                                    "selected": false
                                                                }
                                                            }
                                                        ]
                                                    }
                                                }
                                            }
                                        }
                                    }
                                },
                                {
                                    "tabRenderer": {
                                        "title": "Lyrics",
                                        "endpoint": {
                                            "browseEndpoint": {
                                                "browseId": "MPLYt_lyrics_token_999"
                                            }
                                        }
                                    }
                                }
                            ]
                        }
                    }
                }
            }
        }
        """

        let data = Data(nextJSON.utf8)
        do {
            let nextQueue = try InnerTubeNextQueueParser.parse(data: data)
            assertEqual(nextQueue.queue.count, 2, "Next queue contains 2 tracks")
            assertEqual(nextQueue.currentVideoId, "vid_001", "Detected selected track as currentVideoId")
            assertEqual(nextQueue.lyricsBrowseId, "MPLYt_lyrics_token_999", "Extracted lyrics browseId from Lyrics tab")
            assertEqual(nextQueue.queue[0].title, "Track 1", "Track 1 title matches")
            assertEqual(nextQueue.queue[1].artist, "Artist 2", "Track 2 artist matches shortBylineText")
        } catch {
            assert(false, "Next queue parsing failed: \(error)")
        }
    }

    // MARK: - 8. InnerTubeLyricsParser Synchronized & Plain Stress
    static func testInnerTubeLyricsParsing() {
        print("\n[Group 8] InnerTubeLyricsParser Synchronized & Plain Lyrics Stress")

        // 8.1 Plain lyrics with blank lines and whitespace trimming
        let plainLyrics = """

        Look into my eyes
        You will see
        What you mean to me

        Search your heart
        """
        let plainLines = InnerTubeLyricsParser.parseLyricsText(plainLyrics)
        assertEqual(plainLines.count, 4, "Plain lyrics filters out empty lines")
        assertEqual(plainLines[0].text, "Look into my eyes", "Line 0 trimmed text")
        assertEqual(plainLines[0].startTime, 0.0, "Line 0 startTime is 0.0")
        assertEqual(plainLines[1].startTime, 4.0, "Line 1 startTime is 4.0 (+4s step)")
        assertEqual(plainLines[2].startTime, 8.0, "Line 2 startTime is 8.0")
        assertEqual(plainLines[3].startTime, 12.0, "Line 3 startTime is 12.0")

        // 8.2 Synchronized LRC lyrics
        let lrcLyrics = """
        [00:12.30]First synced line
        [01:05.80]Second synced line in minute 1
        [02:30.00]Third synced line
        """
        let lrcLines = InnerTubeLyricsParser.parseLyricsText(lrcLyrics)
        assertEqual(lrcLines.count, 3, "LRC lyrics parsed 3 lines")
        assert(abs(lrcLines[0].startTime - 12.3) < 0.05, "LRC Line 0 startTime is ~12.3s -> \(lrcLines[0].startTime)")
        assert(abs(lrcLines[1].startTime - 65.8) < 0.05, "LRC Line 1 startTime is ~65.8s -> \(lrcLines[1].startTime)")
        assert(abs(lrcLines[2].startTime - 150.0) < 0.05, "LRC Line 2 startTime is ~150.0s -> \(lrcLines[2].startTime)")

        // 8.3 Exotic Unicode lyrics
        let unicodeLyrics = """
        [00:05.00] 炎のように (Like a flame)
        [00:10.00] أغنية جميلة (Beautiful song)
        [00:15.00] Музыка звучит (Music sounds)
        """
        let unicodeLines = InnerTubeLyricsParser.parseLyricsText(unicodeLyrics)
        assertEqual(unicodeLines.count, 3, "Unicode LRC parsed cleanly")
        assertEqual(unicodeLines[0].text, "炎のように (Like a flame)", "Japanese text preserved")
        assertEqual(unicodeLines[1].text, "أغنية جميلة (Beautiful song)", "Arabic text preserved")
        assertEqual(unicodeLines[2].text, "Музыка звучит (Music sounds)", "Cyrillic text preserved")

        // 8.4 Deep nested browse response with musicDescriptionShelfRenderer
        let lyricsBrowseJSON = """
        {
            "contents": {
                "sectionListRenderer": {
                    "contents": [
                        {
                            "musicDescriptionShelfRenderer": {
                                "description": {
                                    "runs": [
                                        { "text": "[00:01.00]Line A\\n[00:05.00]Line B" }
                                    ]
                                }
                            }
                        }
                    ]
                }
            }
        }
        """
        let browseData = Data(lyricsBrowseJSON.utf8)
        do {
            let parsedBrowseLyrics = try InnerTubeLyricsParser.parse(data: browseData)
            assertEqual(parsedBrowseLyrics.count, 2, "Parsed lyrics from musicDescriptionShelfRenderer")
            assertEqual(parsedBrowseLyrics[0].text, "Line A", "Line A matches")
            assertEqual(parsedBrowseLyrics[1].text, "Line B", "Line B matches")
        } catch {
            assert(false, "Lyrics browse parse failed: \(error)")
        }
    }

    // MARK: - 9. YTMusicClient URL & Header Injection Stress
    static func testYTMusicClientURLAndHeaderBuilding() {
        print("\n[Group 9] YTMusicClient URL & Header Injection Stress")

        let manager = CookieSyncManager.shared
        let client = YTMusicClient(cookieSyncManager: manager)

        // 9.1 Leading slash normalization
        let req1 = client.buildRequest(endpoint: "/browse", bodyData: Data("{}".utf8))
        assertEqual(req1.url?.absoluteString, "https://music.youtube.com/youtubei/v1/browse", "Leading slash stripped in URL")

        // 9.2 Subpath endpoint
        let req2 = client.buildRequest(endpoint: "music/get_search_suggestions", bodyData: Data("{}".utf8))
        assertEqual(req2.url?.absoluteString, "https://music.youtube.com/youtubei/v1/music/get_search_suggestions", "Subpath endpoint constructed accurately")

        // 9.3 HTTP Method
        assertEqual(req1.httpMethod, "POST", "HTTP method is POST")

        // 9.4 Mandatory client headers
        assertEqual(req1.value(forHTTPHeaderField: "Content-Type"), "application/json", "Content-Type is application/json")
        assert(req1.value(forHTTPHeaderField: "User-Agent")?.contains("Safari") == true, "User-Agent header present")
        assertEqual(req1.value(forHTTPHeaderField: "Origin"), "https://music.youtube.com", "Origin is https://music.youtube.com")
        assertEqual(req1.value(forHTTPHeaderField: "Referer"), "https://music.youtube.com/", "Referer is https://music.youtube.com/")
        assertEqual(req1.value(forHTTPHeaderField: "X-Origin"), "https://music.youtube.com", "X-Origin matches Origin")
        assertEqual(req1.value(forHTTPHeaderField: "X-YouTube-Client-Name"), "67", "X-YouTube-Client-Name is 67 (WEB_REMIX)")
        assertEqual(req1.value(forHTTPHeaderField: "X-YouTube-Client-Version"), "1.20240101.01.00", "X-YouTube-Client-Version matches")
        assertEqual(req1.value(forHTTPHeaderField: "X-Goog-AuthUser"), "0", "X-Goog-AuthUser is 0")

        // 9.5 Guest (unauthenticated) mode omits Authorization header
        manager.setCookiesForTesting([])
        let unauthReq = client.buildRequest(endpoint: "browse", bodyData: Data("{}".utf8))
        assert(unauthReq.value(forHTTPHeaderField: "Authorization") == nil, "Unauthenticated request omits Authorization header")
        assert(unauthReq.value(forHTTPHeaderField: "Cookie") == nil, "Empty cookies request omits Cookie header")

        // 9.6 Authenticated mode injects Cookie and SAPISIDHASH Authorization
        let testCookie = HTTPCookie(properties: [
            .domain: ".youtube.com",
            .path: "/",
            .name: "SAPISID",
            .value: "live_test_sapisid_token"
        ])!
        manager.setCookiesForTesting([testCookie])
        let authReq = client.buildRequest(endpoint: "browse", bodyData: Data("{}".utf8))
        assert(authReq.value(forHTTPHeaderField: "Cookie")?.contains("SAPISID=live_test_sapisid_token") == true, "Injected Cookie header")
        let injectedAuth = authReq.value(forHTTPHeaderField: "Authorization")
        assert(injectedAuth != nil, "Injected Authorization header")
        assert(injectedAuth!.hasPrefix("SAPISIDHASH "), "Authorization header starts with SAPISIDHASH prefix")
    }

    // MARK: - 10. YTMusicClient Error Mapping & Protocol Mocking
    static func testYTMusicClientErrorMappingAndMocking() {
        print("\n[Group 10] YTMusicClient HTTP Error Mapping & URLSession Mocking")

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [InnerTubeMockURLProtocol.self]
        let mockSession = URLSession(configuration: config)
        let client = YTMusicClient(session: mockSession)

        let semaphore = DispatchSemaphore(value: 0)

        // Case 1: Empty response body -> YTMusicClientError.emptyResponse
        InnerTubeMockURLProtocol.mockHandler = { request in
            let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (res, Data())
        }

        Task {
            do {
                _ = try await client.fetchHome()
                assert(false, "Empty response should throw emptyResponse error")
            } catch let err as YTMusicClientError {
                switch err {
                case .emptyResponse:
                    assert(true, "Correctly threw YTMusicClientError.emptyResponse on 0-byte body")
                default:
                    assert(false, "Expected emptyResponse, got \(err)")
                }
            } catch {
                assert(false, "Expected YTMusicClientError, got \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()

        // Case 2: HTTP 400 Bad Request -> YTMusicClientError.httpError(400)
        InnerTubeMockURLProtocol.mockHandler = { request in
            let res = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            return (res, Data("Bad Request".utf8))
        }

        Task {
            do {
                _ = try await client.search(query: "test")
                assert(false, "HTTP 400 should throw httpError")
            } catch let err as YTMusicClientError {
                switch err {
                case .httpError(let code, let body):
                    assertEqual(code, 400, "Mapped HTTP 400 status code")
                    assertEqual(body, "Bad Request", "Captured HTTP error response body")
                default:
                    assert(false, "Expected httpError(400), got \(err)")
                }
            } catch {
                assert(false, "Expected YTMusicClientError, got \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()

        // Case 3: HTTP 401 Unauthorized -> YTMusicClientError.httpError(401)
        InnerTubeMockURLProtocol.mockHandler = { request in
            let res = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!
            return (res, Data("Unauthorized token expired".utf8))
        }

        Task {
            do {
                _ = try await client.fetchHome()
                assert(false, "HTTP 401 should throw httpError")
            } catch let err as YTMusicClientError {
                switch err {
                case .httpError(let code, _):
                    assertEqual(code, 401, "Mapped HTTP 401 status code")
                default:
                    assert(false, "Expected httpError(401), got \(err)")
                }
            } catch {
                assert(false, "Expected YTMusicClientError, got \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()

        // Case 4: HTTP 500 Internal Server Error -> YTMusicClientError.httpError(500)
        InnerTubeMockURLProtocol.mockHandler = { request in
            let res = HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!
            return (res, Data("Internal Google Server Error".utf8))
        }

        Task {
            do {
                _ = try await client.fetchSearchSuggestions(query: "test")
                assert(false, "HTTP 500 should throw httpError")
            } catch let err as YTMusicClientError {
                switch err {
                case .httpError(let code, _):
                    assertEqual(code, 500, "Mapped HTTP 500 status code")
                default:
                    assert(false, "Expected httpError(500), got \(err)")
                }
            } catch {
                assert(false, "Expected YTMusicClientError, got \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()

        // Case 5: Network failure (offline / timeout) -> YTMusicClientError.networkError
        InnerTubeMockURLProtocol.mockHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }

        Task {
            do {
                _ = try await client.fetchNextQueue(videoId: "abc")
                assert(false, "Network failure should throw networkError")
            } catch let err as YTMusicClientError {
                switch err {
                case .networkError(let underlying):
                    assert(underlying is URLError, "Mapped underlying URLError into networkError")
                default:
                    assert(false, "Expected networkError, got \(err)")
                }
            } catch {
                assert(false, "Expected YTMusicClientError, got \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()
    }

    // MARK: - 11. Hybrid Lyrics Resolution Hierarchy Stress
    static func testYTMusicClientLyricsResolutionHierarchy() {
        print("\n[Group 11] YTMusicClient Hybrid Lyrics Resolution Hierarchy")

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [InnerTubeMockURLProtocol.self]
        let mockSession = URLSession(configuration: config)
        let client = YTMusicClient(session: mockSession)

        let semaphore = DispatchSemaphore(value: 0)

        // Case 1: Primary InnerTube returns lyrics via /browse
        InnerTubeMockURLProtocol.mockHandler = { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString.contains("/next") {
                let nextPayload = """
                {
                    "contents": {
                        "singleColumnMusicWatchNextResultsRenderer": {
                            "tabbedRenderer": {
                                "watchNextTabbedResultsRenderer": {
                                    "tabs": [
                                        {
                                            "tabRenderer": {
                                                "title": "Lyrics",
                                                "endpoint": { "browseEndpoint": { "browseId": "MPLYT_123" } }
                                            }
                                        }
                                    ]
                                }
                            }
                        }
                    }
                }
                """
                let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, Data(nextPayload.utf8))
            } else if urlString.contains("/browse") {
                let lyricsPayload = """
                {
                    "contents": {
                        "sectionListRenderer": {
                            "contents": [
                                {
                                    "musicDescriptionShelfRenderer": {
                                        "description": {
                                            "runs": [{ "text": "[00:10.00]InnerTube Primary Synced Line" }]
                                        }
                                    }
                                }
                            ]
                        }
                    }
                }
                """
                let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, Data(lyricsPayload.utf8))
            }
            let res = HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!
            return (res, Data())
        }

        Task {
            do {
                let lines = try await client.fetchLyrics(videoId: "test_vid")
                assertEqual(lines.count, 1, "Primary InnerTube lyrics returned")
                assertEqual(lines[0].text, "InnerTube Primary Synced Line", "Lyrics text matches InnerTube source")
            } catch {
                assert(false, "fetchLyrics threw unexpectedly: \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()

        // Case 2: InnerTube has no lyrics -> LRCLIB fallback returns synced lyrics
        InnerTubeMockURLProtocol.mockHandler = { request in
            let urlString = request.url?.absoluteString ?? ""
            if urlString.contains("/next") {
                // Next returns tabs without lyrics browseId
                let nextPayload = "{\"contents\": {}}"
                let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, Data(nextPayload.utf8))
            } else if urlString.contains("/player") {
                let playerPayload = """
                {
                    "videoDetails": {
                        "title": "Blinding Lights",
                        "author": "The Weeknd"
                    }
                }
                """
                let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, Data(playerPayload.utf8))
            } else if urlString.contains("lrclib.net") {
                let lrclibPayload = """
                {
                    "syncedLyrics": "[00:25.50]I said, ooh, I'm blinded by the lights"
                }
                """
                let res = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (res, Data(lrclibPayload.utf8))
            }
            let res = HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!
            return (res, Data())
        }

        Task {
            do {
                let lines = try await client.fetchLyrics(videoId: "test_vid")
                assertEqual(lines.count, 1, "LRCLIB fallback returned lyrics")
                assertEqual(lines[0].text, "I said, ooh, I'm blinded by the lights", "Lyrics text matches LRCLIB fallback")
            } catch {
                assert(false, "fetchLyrics fallback threw unexpectedly: \(error)")
            }
            semaphore.signal()
        }
        semaphore.wait()
    }
}
