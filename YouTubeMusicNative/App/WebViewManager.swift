import Foundation
import WebKit
import AppKit
import SwiftUI

public final class WebViewManager: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    public static let shared = WebViewManager()

    public var webView: WKWebView!
    public var window: NSWindow?
    public var zenHostingView: NSView?

    private var authPopupWindow: NSWindow?
    private var authPopupWebView: WKWebView?

    public var onTrackStateUpdate: ((TrackState) -> Void)?

    private override init() {
        super.init()
        setupWebView()
        setupWindow()
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        let contentController = WKUserContentController()

        // 1. Script injection to capture playback & MediaSession
        let jsSource = """
        (function() {
            let currentState = {
                title: '',
                artist: '',
                album: '',
                artworkUrl: '',
                isPlaying: false,
                currentTime: 0,
                duration: 0,
                volume: 1.0,
                likeStatus: 'INDIFFERENT',
                repeatMode: 'NONE',
                isShuffled: false
            };

            let lastTimeUpdate = 0;
            let currentVideo = null;

            function postState() {
                if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmBridge) {
                    window.webkit.messageHandlers.ytmBridge.postMessage(JSON.stringify(currentState));
                }
            }

            function getBestArtwork(arr) {
                if (!arr || !arr.length) return '';
                return arr[arr.length - 1].src || '';
            }

            function safeDuration(v) {
                return (v && v.duration && !isNaN(v.duration) && isFinite(v.duration)) ? v.duration : 0.0;
            }

            function extractLikeStatus() {
                const renderer = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer') ||
                                 document.querySelector('ytmusic-like-button-renderer');
                if (renderer) {
                    const status = renderer.getAttribute('like-status');
                    if (status === 'LIKE' || status === 'DISLIKE' || status === 'INDIFFERENT') {
                        return status;
                    }
                    const likeBtn = renderer.querySelector('#button-shape-like button, button[aria-label*="Like"], .like');
                    const dislikeBtn = renderer.querySelector('#button-shape-dislike button, button[aria-label*="Dislike"], .dislike');
                    if (likeBtn && likeBtn.getAttribute('aria-pressed') === 'true') return 'LIKE';
                    if (dislikeBtn && dislikeBtn.getAttribute('aria-pressed') === 'true') return 'DISLIKE';
                }
                return 'INDIFFERENT';
            }

            function extractRepeatMode() {
                const repeatBtn = document.querySelector('ytmusic-player-bar .repeat') ||
                                  document.querySelector('tp-yt-paper-icon-button.repeat') ||
                                  document.querySelector('ytmusic-player-bar [aria-label*="Repeat"], ytmusic-player-bar [title*="Repeat"]');
                if (repeatBtn) {
                    const label = ((repeatBtn.getAttribute('aria-label') || '') + ' ' + (repeatBtn.getAttribute('title') || '')).toLowerCase();
                    if (label.includes('repeat one') || label.includes('repeat 1')) return 'ONE';
                    if (label.includes('repeat all')) return 'ALL';
                    if (label.includes('repeat off') || label.includes('no repeat')) return 'NONE';
                    const ariaChecked = repeatBtn.getAttribute('aria-checked');
                    if (ariaChecked === 'true') return 'ALL';
                    if (repeatBtn.innerHTML && repeatBtn.innerHTML.includes('repeat_one')) return 'ONE';
                }
                return 'NONE';
            }

            function extractIsShuffled() {
                const shuffleBtn = document.querySelector('ytmusic-player-bar .shuffle') ||
                                   document.querySelector('tp-yt-paper-icon-button.shuffle') ||
                                   document.querySelector('ytmusic-player-bar [aria-label*="Shuffle"], ytmusic-player-bar [title*="Shuffle"]');
                if (shuffleBtn) {
                    const pressed = shuffleBtn.getAttribute('aria-pressed') || shuffleBtn.getAttribute('aria-checked');
                    if (pressed === 'true') return true;
                    const label = ((shuffleBtn.getAttribute('aria-label') || '') + ' ' + (shuffleBtn.getAttribute('title') || '')).toLowerCase();
                    if (label.includes('shuffle on')) return true;
                    if (shuffleBtn.classList.contains('active') || shuffleBtn.classList.contains('iron-selected')) return true;
                }
                return false;
            }

            function extractDOM() {
                const titleEl = document.querySelector('ytmusic-player-bar .title') || document.querySelector('.content-info-wrapper .title');
                const bylineEl = document.querySelector('ytmusic-player-bar .byline') || document.querySelector('.content-info-wrapper .byline');
                const imgEl = document.querySelector('ytmusic-player-bar .image') || document.querySelector('#thumbnail img');

                if (!currentState.title && titleEl && titleEl.textContent) {
                    currentState.title = titleEl.textContent.trim();
                }
                if (!currentState.artist && bylineEl && bylineEl.textContent) {
                    currentState.artist = bylineEl.textContent.trim();
                }
                if (!currentState.artworkUrl && imgEl && imgEl.src) {
                    currentState.artworkUrl = imgEl.src;
                }

                const newLike = extractLikeStatus();
                const newRepeat = extractRepeatMode();
                const newShuffle = extractIsShuffled();

                let changed = false;
                if (newLike !== currentState.likeStatus) {
                    currentState.likeStatus = newLike;
                    changed = true;
                }
                if (newRepeat !== currentState.repeatMode) {
                    currentState.repeatMode = newRepeat;
                    changed = true;
                }
                if (newShuffle !== currentState.isShuffled) {
                    currentState.isShuffled = newShuffle;
                    changed = true;
                }
                return changed;
            }

            // Transparent spy on navigator.mediaSession to capture metadata for Swift while preserving native WebKit MediaRemote
            if (window.navigator && window.navigator.mediaSession) {
                try {
                    const ms = window.navigator.mediaSession;
                    const origProto = Object.getPrototypeOf(ms);
                    const descriptor = Object.getOwnPropertyDescriptor(origProto, 'metadata');
                    if (descriptor && descriptor.set) {
                        const originalSet = descriptor.set;
                        Object.defineProperty(ms, 'metadata', {
                            set: function(val) {
                                originalSet.call(this, val); // Preserve native WebKit MediaRemote!
                                if (val) {
                                    currentState.title = val.title || '';
                                    currentState.artist = val.artist || '';
                                    currentState.album = val.album || '';
                                    currentState.artworkUrl = getBestArtwork(val.artwork);
                                    extractDOM();
                                    postState(); // Relay to Swift for Dynamic Island & UI
                                }
                            },
                            get: function() {
                                return descriptor.get ? descriptor.get.call(this) : null;
                            },
                            configurable: true
                        });
                    }
                } catch(e) {}
            }

            function attachVideoListeners(video) {
                if (!video || video === currentVideo) return;
                currentVideo = video;

                video.addEventListener('play', () => {
                    currentState.isPlaying = true;
                    currentState.currentTime = video.currentTime;
                    currentState.duration = safeDuration(video);
                    extractDOM();
                    postState();
                });

                video.addEventListener('pause', () => {
                    currentState.isPlaying = false;
                    currentState.currentTime = video.currentTime;
                    currentState.duration = safeDuration(video);
                    extractDOM();
                    postState();
                });

                video.addEventListener('timeupdate', () => {
                    const now = Date.now();
                    if (now - lastTimeUpdate >= 500) {
                        lastTimeUpdate = now;
                        currentState.currentTime = video.currentTime;
                        currentState.duration = safeDuration(video);
                        currentState.isPlaying = !video.paused;
                        postState();
                    }
                });

                video.addEventListener('durationchange', () => {
                    currentState.duration = safeDuration(video);
                    postState();
                });

                video.addEventListener('volumechange', () => {
                    currentState.volume = video.volume;
                    postState();
                });

                // Initial state capture from this video element
                currentState.isPlaying = !video.paused;
                currentState.currentTime = video.currentTime;
                currentState.duration = safeDuration(video);
                currentState.volume = video.volume;
                extractDOM();
                postState();
            }

            function checkAndHook() {
                const video = document.querySelector('video');
                if (video && video !== currentVideo) {
                    attachVideoListeners(video);
                } else {
                    if (extractDOM()) {
                        postState();
                    }
                }
            }

            // Periodic fallback check (1000ms)
            setInterval(() => {
                checkAndHook();
                const video = document.querySelector('video');
                if (video) {
                    const isPlaying = !video.paused;
                    if (isPlaying !== currentState.isPlaying) {
                        currentState.isPlaying = isPlaying;
                        currentState.currentTime = video.currentTime;
                        currentState.duration = safeDuration(video);
                        extractDOM();
                        postState();
                    }
                }
            }, 1000);

            // MutationObserver to detect video replacement and DOM changes
            const observer = new MutationObserver(() => {
                checkAndHook();
            });

            if (document.body) {
                observer.observe(document.body, { childList: true, subtree: true });
            } else {
                document.addEventListener('DOMContentLoaded', () => {
                    if (document.body) {
                        observer.observe(document.body, { childList: true, subtree: true });
                    }
                });
            }

            checkAndHook();

            window.playVideo = function(videoId) {
                if (!videoId) return;
                // 1. Instant track switching via YouTube internal movie_player API (No page reload)
                const p = document.getElementById('movie_player') ||
                          (document.querySelector('ytmusic-player') && document.querySelector('ytmusic-player').player_) ||
                          (document.querySelector('#player') && document.querySelector('#player').player_);
                if (p && typeof p.loadVideoByPlayerVars === 'function') {
                    p.loadVideoByPlayerVars({ videoId: videoId });
                    p.playVideo();
                    return;
                }
                if (p && typeof p.loadVideoById === 'function') {
                    p.loadVideoById(videoId);
                    p.playVideo();
                    return;
                }
                // 2. Click matching element in queue or on page
                const queueItem = document.querySelector(`ytmusic-player-queue-item[video-id="${videoId}"], [video-id="${videoId}"], a[href*="${videoId}"]`);
                if (queueItem) {
                    queueItem.click();
                    return;
                }
                // 3. Fallback to navigation
                location.href = 'https://music.youtube.com/watch?v=' + videoId;
            };

            function harvestQueue() {
                try {
                    const queueItems = document.querySelectorAll('ytmusic-player-queue-item');
                    if (queueItems && queueItems.length > 0) {
                        const tracks = [];
                        queueItems.forEach(item => {
                            const tEl = item.querySelector('.song-title, .title');
                            const aEl = item.querySelector('.byline, .artist-name');
                            const dEl = item.querySelector('.duration');
                            const imgEl = item.querySelector('img');
                            const title = tEl ? tEl.textContent.trim() : '';
                            const artist = aEl ? aEl.textContent.trim() : '';
                            const duration = dEl ? dEl.textContent.trim() : '3:30';
                            let img = (imgEl && imgEl.src && !imgEl.src.startsWith('data:')) ? imgEl.src : '';
                            let vid = item.getAttribute('video-id') || '';
                            if (!vid && img && img.indexOf('/vi/') !== -1) {
                                vid = img.split('/vi/')[1].split('/')[0];
                            }
                            if (!img && vid) {
                                img = 'https://i.ytimg.com/vi/' + vid + '/hqdefault.jpg';
                            }
                            if (title) {
                                tracks.push({
                                    title: title,
                                    artist: artist,
                                    duration: duration,
                                    artworkUrl: img,
                                    videoId: vid,
                                    query: title + ' ' + artist
                                });
                            }
                        });
                        if (tracks.length > 0 && window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmQueue) {
                            window.webkit.messageHandlers.ytmQueue.postMessage(JSON.stringify({ queue: tracks }));
                        }
                    }
                } catch(e) {}
            }

            setInterval(harvestQueue, 4000);

            window.playSearchResult = function(query) {
                if (!query) return;
                fetch('/youtubei/v1/search', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        context: { client: { clientName: 'WEB_REMIX', clientVersion: '1.20240101.01.00' } },
                        query: query
                    })
                })
                .then(r => r.json())
                .then(data => {
                    try {
                        const sections = data.contents.tabbedSearchResultsRenderer.tabs[0].tabRenderer.content.sectionListRenderer.contents;
                        for (const sec of sections) {
                            const items = (sec.musicCardShelfRenderer && [sec.musicCardShelfRenderer]) ||
                                          (sec.musicShelfRenderer && sec.musicShelfRenderer.contents) || [];
                            for (const item of items) {
                                const renderer = item.musicResponsiveListItemRenderer || item;
                                const tapDesc = renderer.onTap || (renderer.title && renderer.title.runs && renderer.title.runs[0].navigationEndpoint);
                                const vid = (tapDesc && tapDesc.watchEndpoint && tapDesc.watchEndpoint.videoId) ||
                                            (renderer.playlistItemData && renderer.playlistItemData.videoId);
                                if (vid) {
                                    window.playVideo(vid);
                                    return;
                                }
                            }
                        }
                    } catch(e) {}
                    location.href = 'https://music.youtube.com/search?q=' + encodeURIComponent(query);
                })
                .catch(() => {
                    location.href = 'https://music.youtube.com/search?q=' + encodeURIComponent(query);
                });
            };

            function harvestCatalog() {
                try {
                    const shelves = [];
                    const shelfEls = document.querySelectorAll('ytmusic-carousel-shelf-renderer, ytmusic-shelf-renderer');
                    shelfEls.forEach((shelfEl) => {
                        const titleEl = shelfEl.querySelector('.title, h2, #title');
                        const shelfTitle = titleEl ? titleEl.textContent.trim() : '';
                        if (!shelfTitle) return;
                        const cards = [];
                        const items = shelfEl.querySelectorAll('ytmusic-two-row-item-renderer');
                        items.forEach((itemEl) => {
                            const tEl = itemEl.querySelector('.title a, .title');
                            const subEl = itemEl.querySelector('.subtitle');
                            const imgEl = itemEl.querySelector('img');
                            const itemTitle = tEl ? tEl.textContent.trim() : '';
                            const itemSub = subEl ? subEl.textContent.trim() : '';
                            const href = tEl && tEl.href ? tEl.href : '';
                            let vid = '';
                            const match = href.match(/[?&]v=([^&]+)/);
                            if (match) vid = match[1];
                            let itemImg = '';
                            if (imgEl) {
                                const src = imgEl.src || imgEl.getAttribute('src') || '';
                                if (src && !src.startsWith('data:')) {
                                    itemImg = src;
                                }
                            }
                            if (!itemImg && vid) {
                                itemImg = 'https://i.ytimg.com/vi/' + vid + '/hqdefault.jpg';
                            }
                            if (itemTitle && (itemImg || vid)) {
                                cards.push({
                                    title: itemTitle,
                                    subtitle: itemSub,
                                    artworkUrl: itemImg,
                                    videoId: vid,
                                    query: itemTitle + ' ' + itemSub
                                });
                            }
                        });
                        if (cards.length > 0) {
                            shelves.push({
                                title: shelfTitle,
                                cards: cards
                            });
                        }
                    });
                    if (shelves.length > 0 && window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmCatalog) {
                        window.webkit.messageHandlers.ytmCatalog.postMessage(JSON.stringify({ shelves: shelves }));
                    }
                } catch(e) {}
            }

            window.addEventListener('load', () => setTimeout(harvestCatalog, 2000));
            setTimeout(harvestCatalog, 3000);
            setTimeout(harvestCatalog, 6000);

            window.fetchYTMQuickSuggestions = function(query) {
                return fetch('/youtubei/v1/music/get_search_suggestions?prettyPrint=false', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        context: { client: { clientName: 'WEB_REMIX', clientVersion: '1.20231201.01.00' } },
                        input: query
                    })
                }).then(res => res.json()).then(data => {
                    const results = [];
                    try {
                        const contents = data.contents[0].searchSuggestionsSectionRenderer.contents;
                        for (const item of contents) {
                            if (item.searchSuggestionRenderer) {
                                const runs = item.searchSuggestionRenderer.suggestion.runs;
                                const text = runs.map(r => r.text).join('');
                                results.push(text);
                            }
                        }
                    } catch (e) {}
                    return results;
                }).catch(err => []);
            };
        })();
        """

        let userScript = WKUserScript(source: jsSource, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        contentController.addUserScript(userScript)
        contentController.add(self, name: "ytmBridge")
        contentController.add(self, name: "ytmCatalog")
        contentController.add(self, name: "ytmQueue")

        // 2. Custom clean CSS injection (hide upsells/banners & native macOS polish)
        let cssSource = """
        /* Hide promotional upsell banners, mealbars, and upgrade modals */
        ytmusic-mealbar-promo-renderer,
        ytmusic-banner-renderer,
        ytmusic-banner-promo-renderer,
        ytmusic-upsell-dialog-renderer,
        ytmusic-popup-container ytmusic-mealbar-promo-renderer,
        tp-yt-paper-dialog:has(ytmusic-mealbar-promo-renderer),
        tp-yt-paper-dialog:has(ytmusic-upsell-dialog-renderer),
        ytmusic-consent-bump-v2-renderer,
        #upgrade-button,
        a[href*="music_premium"],
        a[aria-label*="Upgrade"],
        ytmusic-guide-entry-renderer:has(a[href*="music_premium"]) {
            display: none !important;
            visibility: hidden !important;
            pointer-events: none !important;
        }

        /* Inset top nav bar for macOS window traffic lights */
        ytmusic-nav-bar #left-content {
            padding-left: 76px !important;
        }

        ytmusic-nav-bar {
            background: rgba(14, 14, 18, 0.70) !important;
            backdrop-filter: blur(24px) !important;
            -webkit-backdrop-filter: blur(24px) !important;
            border-bottom: 1px solid rgba(255, 255, 255, 0.06) !important;
        }

        /* Apple Music style dark glass bottom player bar */
        ytmusic-player-bar {
            background: rgba(18, 18, 24, 0.82) !important;
            backdrop-filter: blur(32px) saturate(180%) !important;
            -webkit-backdrop-filter: blur(32px) saturate(180%) !important;
            border-top: 1px solid rgba(255, 255, 255, 0.08) !important;
        }

        /* Seamless translucent canvas so fluid aurora mesh shines through softly */
        body, #layout, ytmusic-app-layout, ytmusic-browse-response {
            background-color: transparent !important;
        }

        /* Smooth Apple typography & momentum scrolling */
        body, * {
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif !important;
        }

        html, body {
            scroll-behavior: smooth !important;
            -webkit-overflow-scrolling: touch !important;
        }
        """
        let cssScript = WKUserScript(source: """
        (function() {
            function injectCSS() {
                if (document.getElementById('ytm-native-custom-style')) return;
                const style = document.createElement('style');
                style.id = 'ytm-native-custom-style';
                style.textContent = `\(cssSource)`;
                (document.head || document.documentElement).appendChild(style);
            }
            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', injectCSS);
            } else {
                injectCSS();
            }
        })();
        """, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        contentController.addUserScript(cssScript)

        config.userContentController = contentController
        config.websiteDataStore = .default()
        config.allowsAirPlayForMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        // Create standard desktop Safari user agent so Google login works seamlessly
        webView = WKWebView(frame: .zero, configuration: config)
        webView.setValue(false, forKey: "drawsBackground")
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15"
        webView.navigationDelegate = self
        webView.uiDelegate = self

        if #available(macOS 13.3, *) {
            webView.isInspectable = true
        }

        // Load YouTube Music
        if let url = URL(string: "https://music.youtube.com") {
            webView.load(URLRequest(url: url))
        }
    }

private final class YTMMainWindow: NSWindow {
    override var minSize: NSSize {
        get { NSSize(width: 800, height: 600) }
        set { super.minSize = NSSize(width: 800, height: 600) }
    }
}

    private func setupWindow() {
        let window = YTMMainWindow(
            contentRect: NSRect(x: 100, y: 100, width: 1100, height: 750),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = "YouTube Music"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 800, height: 600)
        window.setFrameAutosaveName("YTMMainWindow")
        window.collectionBehavior = [.fullScreenPrimary]

        // Ensure restored frame is on an active, visible screen
        if let mainScreen = NSScreen.main ?? NSScreen.screens.first {
            let vis = mainScreen.visibleFrame
            let frame = window.frame
            if !vis.intersects(frame) || frame.origin.x >= vis.maxX || frame.origin.y >= vis.maxY || frame.origin.y < vis.minY {
                window.center()
            }
        }

        // Custom window delegate so closing hides the window instead of killing playback
        window.delegate = self
        self.window = window
    }

    public func ensureMainWindow() {
        guard let window = self.window, !(window.contentView is NSHostingView<MainWindowView>) else { return }
        window.contentView = NSHostingView(rootView: MainWindowView(appState: AppState.shared))
        window.minSize = NSSize(width: 800, height: 600)
    }

    public func updateZenMode(isZen: Bool) {
        // AppState.isZenMode reactively transitions MainWindowView
    }

    public func playVideo(videoId: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let js = """
            if (window.playVideo) {
                window.playVideo("\(videoId)");
            } else {
                location.href = 'https://music.youtube.com/watch?v=\(videoId)';
            }
            """
            self.webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    public func searchAndPlay(query: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let escaped = query.replacingOccurrences(of: "\\", with: "\\\\")
                               .replacingOccurrences(of: "\"", with: "\\\"")
                               .replacingOccurrences(of: "\n", with: " ")
            let js = "if (window.playSearchResult) { window.playSearchResult(\"\(escaped)\"); }"
            self.webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    public func fetchSearchSuggestions(query: String, completion: @escaping ([String]) -> Void) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else {
                completion([])
                return
            }
            let escaped = query.replacingOccurrences(of: "\\", with: "\\\\")
                               .replacingOccurrences(of: "\"", with: "\\\"")
                               .replacingOccurrences(of: "\n", with: " ")
            let js = "if (window.fetchYTMQuickSuggestions) { window.fetchYTMQuickSuggestions(\"\(escaped)\"); } else { Promise.resolve([]); }"
            self.webView.evaluateJavaScript(js) { result, error in
                if let suggestions = result as? [String] {
                    completion(suggestions)
                } else {
                    completion([])
                }
            }
        }
    }

    public func loadYouTubeMusic() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let url = URL(string: "https://music.youtube.com") {
                self.webView.load(URLRequest(url: url))
            }
        }
    }

    public func showPlayerWindow() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.ensureMainWindow()
            NSApp.activate(ignoringOtherApps: true)
            if let url = self.webView.url, url.absoluteString == "about:blank" || url.host == nil {
                self.loadYouTubeMusic()
            }
            guard let window = self.window else { return }

            // Ensure window is on-screen and visible on the active display
            if let mainScreen = NSScreen.main ?? NSScreen.screens.first {
                let vis = mainScreen.visibleFrame
                let frame = window.frame
                if !vis.intersects(frame) || frame.origin.x >= vis.maxX || frame.origin.y >= vis.maxY || frame.origin.y < vis.minY {
                    window.center()
                }
            }

            window.orderFrontRegardless()
            window.makeKeyAndOrderFront(nil)
        }
    }

    public func hidePlayerWindow() {
        DispatchQueue.main.async {
            self.window?.orderOut(nil)
        }
    }

    // MARK: - Native Playback Controls (Executed directly in WebView)
    public func togglePlay() {
        let js = """
        (function() {
            const v = document.querySelector('video');
            if (v) {
                if (v.paused) { v.play(); } else { v.pause(); }
            }
            const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func play() {
        let js = """
        (function() {
            const v = document.querySelector('video');
            if (v && v.paused) { v.play(); }
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func pause() {
        let js = """
        (function() {
            const v = document.querySelector('video');
            if (v && !v.paused) { v.pause(); }
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func next() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .next-button') ||
                        document.querySelector('.next-button') ||
                        document.querySelector('#left-controls .next-button');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func previous() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .previous-button') ||
                        document.querySelector('.previous-button') ||
                        document.querySelector('#left-controls .previous-button');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func toggleLike() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar ytmusic-like-button-renderer #button-shape-like button') ||
                        document.querySelector('ytmusic-like-button-renderer #button-shape-like button') ||
                        document.querySelector('ytmusic-player-bar .like') ||
                        document.querySelector('ytmusic-player-bar [aria-label*="Like"]');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func toggleShuffle() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .shuffle') ||
                        document.querySelector('tp-yt-paper-icon-button.shuffle') ||
                        document.querySelector('ytmusic-player-bar [aria-label*="Shuffle"], ytmusic-player-bar [title*="Shuffle"]');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func toggleRepeat() {
        let js = """
        (function() {
            const btn = document.querySelector('ytmusic-player-bar .repeat') ||
                        document.querySelector('tp-yt-paper-icon-button.repeat') ||
                        document.querySelector('ytmusic-player-bar [aria-label*="Repeat"], ytmusic-player-bar [title*="Repeat"]');
            if (btn) btn.click();
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func seek(to seconds: Double) {
        let js = "if (document.querySelector('video')) document.querySelector('video').currentTime = \(seconds);"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func setVolume(_ volume: Double) {
        let clamped = max(0.0, min(1.0, volume))
        let js = "if (document.querySelector('video')) document.querySelector('video').volume = \(clamped);"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func adjustVolume(by delta: Double) {
        let js = """
        (function() {
            const v = document.querySelector('video');
            if (v) {
                v.volume = Math.max(0.0, Math.min(1.0, v.volume + (\(delta))));
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func togglePictureInPicture() {
        let js = """
        (function() {
            const v = document.querySelector('video');
            if (v && v.webkitSupportsPresentationMode && v.webkitSupportsPresentationMode('picture-in-picture')) {
                const current = v.webkitPresentationMode;
                v.webkitSetPresentationMode(current === 'picture-in-picture' ? 'inline' : 'picture-in-picture');
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - Navigation & URL Handling
    private func isAllowedInternalURL(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else {
            return url.scheme == "about" || url.scheme == "data"
        }
        let allowedDomains = [
            "music.youtube.com",
            "youtube.com",
            "accounts.google.com",
            "google.com",
            "googleusercontent.com",
            "gstatic.com",
            "googleapis.com"
        ]
        if allowedDomains.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
            return true
        }
        // Match regional Google / YouTube domains (e.g. google.co.in, accounts.google.co.in)
        if host.hasPrefix("google.") || host.contains(".google.") ||
           host.hasPrefix("youtube.") || host.contains(".youtube.") {
            return true
        }
        return false
    }

    // MARK: - WKNavigationDelegate
    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" || scheme == "about" else {
            decisionHandler(.allow)
            return
        }

        if navigationAction.targetFrame == nil {
            if isAllowedInternalURL(url) {
                // If it's a popup or blank target within Google / YouTube, load directly or allow
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(.cancel)
            return
        }

        if isAllowedInternalURL(url) {
            decisionHandler(.allow)
        } else {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let url = webView.url else { return }
        let urlString = url.absoluteString

        // If the webview ended up on about:blank or completed a login SetSID redirect, return to YouTube Music
        if webView === self.webView {
            if urlString == "about:blank" ||
               (urlString.contains("accounts.google") && !urlString.contains("signin") && !urlString.contains("ServiceLogin") && !urlString.contains("v3/signin")) ||
               urlString.contains("/accounts/SetSID") ||
               urlString.contains("CheckCookie") {
                self.loadYouTubeMusic()
            }
        }
    }

    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("[WebViewManager] Failed provisional navigation: \(error.localizedDescription)")
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("[WebViewManager] Failed navigation: \(error.localizedDescription)")
    }

    // MARK: - WKUIDelegate (Authentication Popups & Window Management)
    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url, isAllowedInternalURL(url) else {
            if let externalUrl = navigationAction.request.url {
                NSWorkspace.shared.open(externalUrl)
            }
            return nil
        }

        // Create an auth popup window so Google Sign-In can execute window.close() safely
        let popup = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 680),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        popup.center()
        popup.title = "Google Sign In"
        popup.isReleasedWhenClosed = false

        configuration.websiteDataStore = .default()
        let popupWebView = WKWebView(frame: popup.contentView!.bounds, configuration: configuration)
        popupWebView.autoresizingMask = [.width, .height]
        popupWebView.customUserAgent = self.webView.customUserAgent
        popupWebView.navigationDelegate = self
        popupWebView.uiDelegate = self

        popup.contentView = popupWebView
        self.authPopupWindow = popup
        self.authPopupWebView = popupWebView

        popup.makeKeyAndOrderFront(nil)
        return popupWebView
    }

    public func webViewDidClose(_ webView: WKWebView) {
        if webView === authPopupWebView {
            authPopupWindow?.close()
            authPopupWindow = nil
            authPopupWebView = nil
            // Refresh main player with the freshly authenticated Google cookies
            self.loadYouTubeMusic()
        } else if webView === self.webView {
            // If main webview was instructed to close, navigate back to YouTube Music
            self.loadYouTubeMusic()
        }
    }

    // MARK: - WKScriptMessageHandler
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "ytmQueue",
           let jsonString = message.body as? String,
           let data = jsonString.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let rawQueue = obj["queue"] as? [[String: Any]] {
            var tracks: [CatalogTrack] = []
            for item in rawQueue {
                let title = item["title"] as? String ?? ""
                let artist = item["artist"] as? String ?? ""
                let duration = item["duration"] as? String ?? "3:30"
                let artworkUrl = item["artworkUrl"] as? String ?? ""
                let videoId = item["videoId"] as? String ?? ""
                let query = item["query"] as? String ?? ""
                if !title.isEmpty {
                    tracks.append(CatalogTrack(title: title, artist: artist, duration: duration, artworkUrl: artworkUrl, videoId: videoId, query: query))
                }
            }
            if !tracks.isEmpty {
                DispatchQueue.main.async {
                    AppState.shared.queueTracks = tracks
                }
            }
            return
        }

        if message.name == "ytmCatalog",
           let jsonString = message.body as? String,
           let data = jsonString.data(using: .utf8) {
            if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let rawShelves = obj["shelves"] as? [[String: Any]] {
                var shelves: [CatalogShelf] = []
                for s in rawShelves {
                    let title = s["title"] as? String ?? ""
                    let cardsRaw = s["cards"] as? [[String: Any]] ?? []
                    var cards: [CatalogCard] = []
                    for c in cardsRaw {
                        let cTitle = c["title"] as? String ?? ""
                        let cSub = c["subtitle"] as? String ?? ""
                        let cArt = c["artworkUrl"] as? String ?? ""
                        let cVid = c["videoId"] as? String ?? ""
                        let cQuery = c["query"] as? String ?? ""
                        if !cTitle.isEmpty {
                            cards.append(CatalogCard(title: cTitle, subtitle: cSub, artworkUrl: cArt, videoId: cVid, query: cQuery))
                        }
                    }
                    if !cards.isEmpty {
                        shelves.append(CatalogShelf(title: title, cards: cards))
                    }
                }
                if !shelves.isEmpty {
                    CatalogService.shared.updateLiveCatalog(shelves: shelves, tracks: [])
                }
            }
            return
        }

        guard message.name == "ytmBridge",
              let jsonString = message.body as? String,
              let data = jsonString.data(using: .utf8) else {
            return
        }

        do {
            let state = try JSONDecoder().decode(TrackState.self, from: data)
            DispatchQueue.main.async {
                self.onTrackStateUpdate?(state)
            }
        } catch {
            print("[WebViewManager] Failed to decode track state: \(error)")
        }
    }
}

extension WebViewManager: NSWindowDelegate {
    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Hide window instead of closing so music keeps playing in background
        sender.orderOut(nil)
        return false
    }
}

