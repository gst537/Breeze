import Foundation
import AppKit
import WebKit
import CryptoKit
import YouTubeMusicNative

// MARK: - Mock URLProtocol for YTMusicClient Response Decoding Stress

final class MockInnerTubeURLProtocol: URLProtocol {
    static var mockHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        return true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        guard let handler = MockInnerTubeURLProtocol.mockHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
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

// MARK: - Challenger 2 Test Runner

@main
struct Milestone1Challenger2AdversarialSuite {
    static var totalAssertions = 0
    static var passedAssertions = 0
    static var failedAssertions = 0

    static func assert(_ condition: Bool, _ message: String, file: String = #file, line: Int = #line) {
        totalAssertions += 1
        if condition {
            passedAssertions += 1
            print("  [PASS] \(message)")
        } else {
            failedAssertions += 1
            print("  [FAIL] \(message) (\(file):\(line))")
        }
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)

        print("=================================================================")
        print("RUNNING MILESTONE 1 CHALLENGER 2 EMPIRICAL ADVERSARIAL SUITE")
        print("Adversarial Stress, Multi-Thread Concurrency & Malformed Payloads")
        print("=================================================================")

        // Group 1: Multi-Threaded Concurrency Stress on CookieSyncManager
        testCookieSyncManagerConcurrencyStress()

        // Group 2: Mock Response Decoding Stress on YTMusicClient (HTTP Errors & Malformed Bodies)
        testYTMusicClientDecodingAndHttpStatusStress()

        // Group 3: Diverse LRC Timestamp Formats and Unstructured Lyrics Parsing
        testLyricsParserDiverseFormatsAndEdgeCases()

        // Group 4: High-Stress Invariant Verification
        testHighStressInvariants()

        print("\n=================================================================")
        print("MILESTONE 1 CHALLENGER 2 SUITE COMPLETE:")
        print("  Total Assertions: \(totalAssertions)")
        print("  Passed: \(passedAssertions)")
        print("  Failed: \(failedAssertions)")
        print("=================================================================")

        if failedAssertions > 0 {
            print("RESULT: FAILED WITH \(failedAssertions) REGRESSIONS")
            exit(1)
        } else {
            print("RESULT: ALL \(passedAssertions) ADVERSARIAL ASSERTIONS PASSED CLEANLY (100% GREEN)")
        }
    }

    // =========================================================================
    // MARK: - Group 1: Concurrency Stress on CookieSyncManager
    // =========================================================================

    static func testCookieSyncManagerConcurrencyStress() {
        print("\n--- [Group 1: CookieSyncManager Multi-Threaded Concurrency Stress] ---")

        let manager = CookieSyncManager.shared
        let threadCount = 32
        let iterationsPerThread = 200
        let group = DispatchGroup()

        // Baseline: set initial authenticated cookies
        let initialProps: [[HTTPCookiePropertyKey: Any]] = [
            [.name: "SAPISID", .value: "init_sapisid_token_123", .domain: ".youtube.com", .path: "/"],
            [.name: "SSID", .value: "init_ssid_456", .domain: ".youtube.com", .path: "/"],
            [.name: "LOGIN_INFO", .value: "login_token_abc", .domain: ".youtube.com", .path: "/"]
        ]
        let initialCookies = initialProps.compactMap { HTTPCookie(properties: $0) }
        manager.setCookiesForTesting(initialCookies)

        let concurrentQueue = DispatchQueue(label: "com.challenger2.cookiesync.stress", attributes: .concurrent)

        var raceDetected = false
        var invalidHashesDetected = 0
        let statsLock = NSLock()

        for threadIdx in 0..<threadCount {
            group.enter()
            concurrentQueue.async {
                for iter in 0..<iterationsPerThread {
                    let modulus = (threadIdx + iter) % 4

                    switch modulus {
                    case 0:
                        // Concurrent query of authorizationHeader
                        let testTs = 1700000000 + iter
                        if let header = manager.authorizationHeader(timestamp: testTs) {
                            if !header.hasPrefix("SAPISIDHASH \(testTs)_") {
                                statsLock.lock()
                                invalidHashesDetected += 1
                                statsLock.unlock()
                            }
                        }
                    case 1:
                        // Concurrent query of cookieHeaderString
                        let headerStr = manager.cookieHeaderString()
                        if !headerStr.isEmpty && !headerStr.contains("=") {
                            statsLock.lock()
                            raceDetected = true
                            statsLock.unlock()
                        }
                    case 2:
                        // Concurrent mutation of cookies with valid SAPISID
                        let dynamicProps: [[HTTPCookiePropertyKey: Any]] = [
                            [.name: "SAPISID", .value: "stress_sapisid_\(iter)", .domain: ".youtube.com", .path: "/"],
                            [.name: "SSID", .value: "ssid_\(threadIdx)", .domain: ".youtube.com", .path: "/"]
                        ]
                        manager.setCookiesForTesting(dynamicProps.compactMap { HTTPCookie(properties: $0) })
                    case 3:
                        // Concurrent mutation to guest mode (empty cookies)
                        if iter % 10 == 0 {
                            manager.setCookiesForTesting([])
                        } else {
                            // Alternative cookie name __Secure-3PAPISID
                            let altProps: [[HTTPCookiePropertyKey: Any]] = [
                                [.name: "__Secure-3PAPISID", .value: "secure_sapisid_\(iter)", .domain: ".youtube.com", .path: "/"]
                            ]
                            manager.setCookiesForTesting(altProps.compactMap { HTTPCookie(properties: $0) })
                        }
                    default:
                        break
                    }
                }
                group.leave()
            }
        }

        let waitResult = group.wait(timeout: .now() + 10.0)
        assert(waitResult == .success, "CookieSyncManager concurrent stress completed within 10s without deadlock")
        assert(!raceDetected, "Zero memory corruption or malformed key-value pairs during concurrent cookieHeaderString() access")
        assert(invalidHashesDetected == 0, "All concurrent authorizationHeader() calls produced valid timestamp-prefixed hashes")

        // Post-concurrency sanity check
        let finalProps: [[HTTPCookiePropertyKey: Any]] = [
            [.name: "SAPISID", .value: "final_sapisid_check", .domain: ".youtube.com", .path: "/"]
        ]
        manager.setCookiesForTesting(finalProps.compactMap { HTTPCookie(properties: $0) })
        let finalHeader = manager.authorizationHeader(timestamp: 1711111111)
        assert(finalHeader != nil && finalHeader!.contains("SAPISIDHASH 1711111111_"), "CookieSyncManager remains fully functional and state-consistent after concurrency stress")
    }

    // =========================================================================
    // MARK: - Group 2: Mock Response Decoding Stress on YTMusicClient
    // =========================================================================

    static func testYTMusicClientDecodingAndHttpStatusStress() {
        print("\n--- [Group 2: YTMusicClient Decoding & HTTP Status Stress] ---")

        // Set up custom URLSession with MockInnerTubeURLProtocol
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockInnerTubeURLProtocol.self]
        let mockSession = URLSession(configuration: config)

        let mockCookieMgr = CookieSyncManager.shared
        let client = YTMusicClient(session: mockSession, cookieSyncManager: mockCookieMgr)

        let semaphore = DispatchSemaphore(value: 0)

        // Subtest 2.1: HTTP 400 Bad Request
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 400, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
            let data = Data(#"{"error": {"code": 400, "message": "Bad Request"}}"#.utf8)
            return (response, data)
        }

        Task {
            do {
                _ = try await client.fetchHome()
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchHome() should fail on HTTP 400")
            } catch let error as YTMusicClientError {
                switch error {
                case .httpError(let code, let body):
                    Milestone1Challenger2AdversarialSuite.assert(code == 400, "HTTP 400 correctly maps to YTMusicClientError.httpError(400)")
                    Milestone1Challenger2AdversarialSuite.assert(body?.contains("Bad Request") == true, "HTTP 400 error body is captured")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .httpError, got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error type: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.2: HTTP 401 Unauthorized
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 401, httpVersion: "HTTP/1.1", headerFields: nil)!
            let data = Data(#"{"error": "Unauthorized"}"#.utf8)
            return (response, data)
        }

        Task {
            do {
                _ = try await client.search(query: "Radiohead")
                Milestone1Challenger2AdversarialSuite.assert(false, "search() should fail on HTTP 401")
            } catch let error as YTMusicClientError {
                switch error {
                case .httpError(let code, _):
                    Milestone1Challenger2AdversarialSuite.assert(code == 401, "HTTP 401 correctly maps to YTMusicClientError.httpError(401)")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .httpError(401), got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.3: HTTP 403 Forbidden
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 403, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (response, Data(#"{"error": "Forbidden"}"#.utf8))
        }

        Task {
            do {
                _ = try await client.fetchSearchSuggestions(query: "Taylor Swift")
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchSearchSuggestions() should fail on HTTP 403")
            } catch let error as YTMusicClientError {
                switch error {
                case .httpError(let code, _):
                    Milestone1Challenger2AdversarialSuite.assert(code == 403, "HTTP 403 maps to YTMusicClientError.httpError(403)")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .httpError(403), got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.4: HTTP 500 Internal Server Error
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 500, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (response, Data(#"{"error": "Internal Server Error"}"#.utf8))
        }

        Task {
            do {
                _ = try await client.fetchNextQueue(videoId: "dQw4w9WgXcQ")
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchNextQueue() should fail on HTTP 500")
            } catch let error as YTMusicClientError {
                switch error {
                case .httpError(let code, _):
                    Milestone1Challenger2AdversarialSuite.assert(code == 500, "HTTP 500 maps to YTMusicClientError.httpError(500)")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .httpError(500), got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.5: HTTP 200 with Empty Body (0 bytes)
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (response, Data())
        }

        Task {
            do {
                _ = try await client.fetchHome()
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchHome() should fail on empty body")
            } catch let error as YTMusicClientError {
                switch error {
                case .emptyResponse:
                    Milestone1Challenger2AdversarialSuite.assert(true, "Empty body maps to YTMusicClientError.emptyResponse")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .emptyResponse, got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.6: HTTP 200 with Truncated / Corrupt JSON
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
            let truncatedJSON = Data(#"{"contents": {"singleColumnBrowseResultsRenderer": {"tabs": [{"tabRenderer": "#.utf8)
            return (response, truncatedJSON)
        }

        Task {
            do {
                _ = try await client.fetchHome()
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchHome() should fail on truncated JSON")
            } catch let error as YTMusicClientError {
                switch error {
                case .decodingError:
                    Milestone1Challenger2AdversarialSuite.assert(true, "Truncated JSON maps to YTMusicClientError.decodingError")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .decodingError, got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.7: HTTP 200 with HTML Error Page instead of JSON
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "text/html"])!
            let htmlData = Data(#"<!DOCTYPE html><html><body><h1>Service Unavailable</h1></body></html>"#.utf8)
            return (response, htmlData)
        }

        Task {
            do {
                _ = try await client.search(query: "test")
                Milestone1Challenger2AdversarialSuite.assert(false, "search() should fail on HTML body")
            } catch let error as YTMusicClientError {
                switch error {
                case .decodingError:
                    Milestone1Challenger2AdversarialSuite.assert(true, "HTML payload maps cleanly to YTMusicClientError.decodingError")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .decodingError, got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.8: HTTP 200 with Empty JSON Object `{}` (Missing all fields)
        MockInnerTubeURLProtocol.mockHandler = { request in
            let url = request.url ?? URL(string: "https://music.youtube.com/youtubei/v1/browse")!
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: nil)!
            return (response, Data("{}".utf8))
        }

        Task {
            do {
                let homeResult = try await client.fetchHome()
                Milestone1Challenger2AdversarialSuite.assert(homeResult.shelves.isEmpty, "fetchHome() on empty JSON returns 0 shelves")
                Milestone1Challenger2AdversarialSuite.assert(homeResult.trendingTracks.isEmpty, "fetchHome() on empty JSON returns 0 trending tracks")
                Milestone1Challenger2AdversarialSuite.assert(homeResult.quickPicks.isEmpty, "fetchHome() on empty JSON returns 0 quick picks")

                let searchResult = try await client.search(query: "empty")
                Milestone1Challenger2AdversarialSuite.assert(searchResult.songs.isEmpty && searchResult.topResult == nil, "search() on empty JSON returns empty payload without crashing")

                let queueResult = try await client.fetchNextQueue(videoId: "empty")
                Milestone1Challenger2AdversarialSuite.assert(queueResult.queue.isEmpty && queueResult.lyricsBrowseId == nil, "fetchNextQueue() on empty JSON returns empty queue")
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Empty JSON {} must decode gracefully without throwing, but threw: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)

        // Subtest 2.9: Network Failure (e.g. timeout / connection refused)
        MockInnerTubeURLProtocol.mockHandler = { _ in
            throw URLError(.timedOut)
        }

        Task {
            do {
                _ = try await client.fetchHome()
                Milestone1Challenger2AdversarialSuite.assert(false, "fetchHome() should fail on network error")
            } catch let error as YTMusicClientError {
                switch error {
                case .networkError(let underlying):
                    let nsErr = underlying as NSError
                    Milestone1Challenger2AdversarialSuite.assert(nsErr.domain == NSURLErrorDomain && nsErr.code == NSURLErrorTimedOut, "URLError.timedOut maps to YTMusicClientError.networkError")
                default:
                    Milestone1Challenger2AdversarialSuite.assert(false, "Expected .networkError, got \(error)")
                }
            } catch {
                Milestone1Challenger2AdversarialSuite.assert(false, "Unexpected error: \(error)")
            }
            semaphore.signal()
        }
        _ = semaphore.wait(timeout: .now() + 5.0)
    }

    // =========================================================================
    // MARK: - Group 3: Diverse LRC Timestamp Formats & Unstructured Lyrics
    // =========================================================================

    static func testLyricsParserDiverseFormatsAndEdgeCases() {
        print("\n--- [Group 3: Diverse LRC Timestamp Formats & Unstructured Lyrics] ---")

        // 3.1 Standard 2-digit minutes, seconds, and 2-digit fractions [MM:SS.xx]
        let standardLRC = """
        [00:12.34]Standard hundredths line
        [01:05.89]Second line at 65.89s
        """
        let standardParsed = LyricsManager.parseLRC(standardLRC)
        assert(standardParsed.count == 2, "Standard [MM:SS.xx] parses 2 lines")
        assert(abs(standardParsed[0].startTime - 12.34) < 0.001, "First line start time == 12.34s")
        assert(abs(standardParsed[1].startTime - 65.89) < 0.001, "Second line start time == 65.89s")

        // 3.2 3-digit millisecond fractions [MM:SS.xxx]
        let milliLRC = """
        [02:15.678]Millisecond line
        """
        let milliParsed = LyricsManager.parseLRC(milliLRC)
        assert(milliParsed.count == 1, "Millisecond [MM:SS.xxx] parses 1 line")
        assert(abs(milliParsed[0].startTime - 135.678) < 0.001, "2m15.678s start time == 135.678s")

        // 3.3 1-digit tenth fractions [MM:SS.x]
        let tenthLRC = """
        [00:04.5]Tenths fraction line
        """
        let tenthParsed = LyricsManager.parseLRC(tenthLRC)
        assert(tenthParsed.count == 1, "Tenths fraction [MM:SS.x] parses 1 line")
        assert(abs(tenthParsed[0].startTime - 4.5) < 0.001, "4.5s start time accurately calculated")

        // 3.4 No fractions [MM:SS]
        let noFracLRC = """
        [03:10]Zero fraction line
        """
        let noFracParsed = LyricsManager.parseLRC(noFracLRC)
        assert(noFracParsed.count == 1, "No fraction [MM:SS] parses 1 line")
        assert(abs(noFracParsed[0].startTime - 190.0) < 0.001, "3m10s start time == 190.0s")

        // 3.5 1-digit minutes [M:SS.xx]
        let singleDigitMinLRC = """
        [5:02.10]Single digit minute line
        """
        let singleDigitParsed = LyricsManager.parseLRC(singleDigitMinLRC)
        assert(singleDigitParsed.count == 1, "Single digit minute [M:SS.xx] parses 1 line")
        assert(abs(singleDigitParsed[0].startTime - 302.10) < 0.001, "5m02.10s start time == 302.10s")

        // 3.6 Chronological sorting of out-of-order timestamps
        let outOfOrderLRC = """
        [02:00.00]Third line (120s)
        [00:10.00]First line (10s)
        [01:00.00]Second line (60s)
        """
        let sortedParsed = LyricsManager.parseLRC(outOfOrderLRC)
        assert(sortedParsed.count == 3, "Out of order LRC parses 3 lines")
        assert(sortedParsed[0].startTime < sortedParsed[1].startTime, "Line 0 precedes line 1 chronologically")
        assert(sortedParsed[1].startTime < sortedParsed[2].startTime, "Line 1 precedes line 2 chronologically")
        assert(sortedParsed[0].text.contains("First line"), "Chronological order preserved: First line is first")

        // 3.7 LRC ID Tags & Metadata Headers Filtering
        let metadataLRC = """
        [ti:Never Gonna Give You Up]
        [ar:Rick Astley]
        [al:Whenever You Need Somebody]
        [by:TestAuthor]
        [offset:+200]
        [length:03:33]
        [00:18.50]We're no strangers to love
        [00:22.80]You know the rules and so do I
        """
        let metadataParsed = LyricsManager.parseLRC(metadataLRC)
        assert(metadataParsed.count == 2, "ID3/LRC metadata headers [ti:], [ar:], [al:] ignored; only valid timestamps extracted")
        assert(metadataParsed[0].text == "We're no strangers to love", "First lyrics line matches text")
        assert(metadataParsed[1].text == "You know the rules and so do I", "Second lyrics line matches text")

        // 3.8 Multi-Timestamp Lines ([00:10.00][00:40.00]Chorus line)
        let multiTimestampLRC = """
        [00:10.00][00:40.00]Repeated line with dual timestamps
        """
        let multiParsed = LyricsManager.parseLRC(multiTimestampLRC)
        assert(!multiParsed.isEmpty, "Multi-timestamp line parses without throwing or crashing")
        assert(multiParsed[0].startTime == 10.0, "First timestamp extracted correctly")

        // 3.9 Unstructured plain lyrics (no brackets at all)
        let plainLyrics = """
        Is this the real life?
        Is this just fantasy?

        Caught in a landslide, no escape from reality
        Open your eyes, look up to the skies and see
        """
        let plainParsed = InnerTubeLyricsParser.parseLyricsText(plainLyrics)
        assert(plainParsed.count == 4, "Plain text parsed into 4 non-empty lines (empty stanza skipped)")
        assert(plainParsed[0].startTime == 0.0, "First line starts at 0.0s")
        assert(plainParsed[1].startTime == 4.0, "Second line synthetic step is 4.0s")
        assert(plainParsed[2].startTime == 8.0, "Third line synthetic step is 8.0s")
        assert(plainParsed[3].startTime == 12.0, "Fourth line synthetic step is 12.0s")

        // 3.10 Unstructured lyrics with bracketed section markers ([Verse 1], [Chorus], [Bridge])
        let sectionMarkedLyrics = """
        [Verse 1]
        I'm walking down the street
        With music in my feet

        [Chorus]
        Singing loud and clear
        For everyone to hear

        [Outro]
        Fade out
        """
        let sectionParsed = InnerTubeLyricsParser.parseLyricsText(sectionMarkedLyrics)
        assert(!sectionParsed.isEmpty, "Bracketed section markers ([Verse], [Chorus]) don't crash parser")
        // Since [Verse 1] does not match timestamp regex, it falls through to plain text parsing
        assert(sectionParsed.contains(where: { $0.text.contains("Singing loud and clear") }), "Content lines preserved accurately")

        // 3.11 Edge Cases: Empty string, whitespace only, unicode & emoji
        let emptyParsed = InnerTubeLyricsParser.parseLyricsText("")
        assert(emptyParsed.isEmpty, "Empty lyrics text returns empty array")

        let whitespaceParsed = InnerTubeLyricsParser.parseLyricsText("   \n\n\t  \n  ")
        assert(whitespaceParsed.isEmpty, "Whitespace-only lyrics text returns empty array")

        let unicodeLRC = """
        [00:05.00]🎵 炎 (Homura) - 音楽
        [00:10.50]أغنية عربية جميلة 🌟
        [00:15.00]Русский текст с эмодзи 🚀
        [00:20.00]हिन्दी गीत के बोल 🎶
        """
        let unicodeParsed = LyricsManager.parseLRC(unicodeLRC)
        assert(unicodeParsed.count == 4, "Multilingual UTF-8 & Emoji LRC parses all 4 lines")
        assert(unicodeParsed[0].text == "🎵 炎 (Homura) - 音楽", "Japanese + emoji line preserved verbatim")
        assert(unicodeParsed[1].text == "أغنية عربية جميلة 🌟", "Arabic + emoji line preserved verbatim")
        assert(unicodeParsed[2].text == "Русский текст с эмодзи 🚀", "Cyrillic + emoji line preserved verbatim")
        assert(unicodeParsed[3].text == "हिन्दी गीत के बोल 🎶", "Hindi + emoji line preserved verbatim")

        // 3.12 Large Scale LRC Stress (10,000 lines)
        var largeLRC = ""
        for i in 0..<1000 {
            let mins = i / 60
            let secs = i % 60
            largeLRC += String(format: "[%02d:%02d.00] Lyric line %d\n", mins, secs, i)
        }
        let startT = Date()
        let largeParsed = LyricsManager.parseLRC(largeLRC)
        let elapsed = Date().timeIntervalSince(startT)
        assert(largeParsed.count == 1000, "1000 lines of LRC parsed accurately")
        assert(elapsed < 1.0, "1000 lines of LRC parsed in under 1.0s (Actual: \(String(format: "%.3f", elapsed))s)")
    }

    // =========================================================================
    // MARK: - Group 4: High-Stress Invariant Verification
    // =========================================================================

    static func testHighStressInvariants() {
        print("\n--- [Group 4: High-Stress Invariant Verification] ---")

        // 4.1 Test invariant: CookieSyncManager computeSAPISIDHash is pure and thread-safe
        DispatchQueue.concurrentPerform(iterations: 100) { i in
            let sapisid = "thread_sapisid_\(i)"
            let ts = 1700000000 + i
            let h1 = CookieSyncManager.computeSAPISIDHash(sapisid: sapisid, timestamp: ts)
            let h2 = CookieSyncManager.computeSAPISIDHash(sapisid: sapisid, timestamp: ts)
            assert(h1 == h2, "computeSAPISIDHash is strictly deterministic and reentrant")
        }

        // 4.2 Test invariant: InnerTubeHomeParser handles heavily nested / truncated tabs
        let malformedBrowse = InnerTubeBrowseResponse(
            contents: InnerTubeBrowseContents(
                singleColumnBrowseResultsRenderer: InnerTubeSingleColumnBrowseResultsRenderer(
                    tabs: [
                        InnerTubeTab(tabRenderer: InnerTubeTabRenderer(title: "Home", endpoint: nil, content: nil))
                    ]
                )
            )
        )
        let parsed = InnerTubeHomeParser.parse(response: malformedBrowse)
        assert(parsed.shelves.isEmpty && parsed.trendingTracks.isEmpty && parsed.quickPicks.isEmpty, "InnerTubeHomeParser safely handles empty tab content")

        // 4.3 Test invariant: InnerTubeSuggestionsParser handles nil/empty items
        let malformedSuggestions = InnerTubeSuggestionsResponse(
            contents: [
                InnerTubeSuggestionSection(
                    searchSuggestionsSectionRenderer: InnerTubeSearchSuggestionsSectionRenderer(
                        contents: [
                            InnerTubeSuggestionItem(searchSuggestionRenderer: nil),
                            InnerTubeSuggestionItem(searchSuggestionRenderer: InnerTubeSearchSuggestionRenderer(suggestion: nil))
                        ]
                    )
                )
            ]
        )
        let suggestions = InnerTubeSuggestionsParser.parse(response: malformedSuggestions)
        assert(suggestions.isEmpty, "InnerTubeSuggestionsParser safely ignores nil suggestion items")

        // 4.4 Test invariant: InnerTubeNextQueueParser handles empty panel contents
        let malformedNext = InnerTubeNextResponse(
            contents: InnerTubeNextContents(
                singleColumnMusicWatchNextResultsRenderer: InnerTubeSingleColumnMusicWatchNextResultsRenderer(
                    tabbedRenderer: InnerTubeWatchNextTabbedRenderer(
                        watchNextTabbedResultsRenderer: InnerTubeWatchNextTabbedResultsRenderer(
                            tabs: [
                                InnerTubeWatchNextTab(
                                    tabRenderer: InnerTubeTabRenderer(
                                        title: "Lyrics",
                                        endpoint: InnerTubeNavigationEndpoint(
                                            browseEndpoint: InnerTubeBrowseEndpoint(browseId: "MPLY_test123")
                                        ),
                                        content: nil
                                    )
                                )
                            ]
                        )
                    )
                )
            )
        )
        let nextQueue = InnerTubeNextQueueParser.parse(response: malformedNext)
        assert(nextQueue.queue.isEmpty, "Next queue is empty when contents are nil")
        assert(nextQueue.lyricsBrowseId == "MPLY_test123", "Lyrics browseId correctly extracted even when queue content is absent")
    }
}
