import Foundation
import WebKit
import AppKit

public final class WebViewManager: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    public static let shared = WebViewManager()

    public var webView: WKWebView!
    public var window: NSWindow?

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

            // Hook navigator.mediaSession
            if (navigator.mediaSession) {
                let origMeta = navigator.mediaSession.metadata;
                Object.defineProperty(navigator.mediaSession, 'metadata', {
                    get() { return origMeta; },
                    set(val) {
                        origMeta = val;
                        if (val) {
                            currentState.title = val.title || '';
                            currentState.artist = val.artist || '';
                            currentState.album = val.album || '';
                            currentState.artworkUrl = getBestArtwork(val.artwork);
                            extractDOM();
                            postState();
                        }
                    },
                    configurable: true
                });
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
        })();
        """

        let userScript = WKUserScript(source: jsSource, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        contentController.addUserScript(userScript)
        contentController.add(self, name: "ytmBridge")

        // 2. Custom clean CSS injection (hide upsells/banners)
        let cssSource = """
        ytmusic-mealbar-promo-renderer,
        ytmusic-banner-renderer,
        #upgrade-button,
        a[href*="music_premium"] {
            display: none !important;
        }
        """
        let cssScript = WKUserScript(source: """
        const style = document.createElement('style');
        style.textContent = `\(cssSource)`;
        document.head.appendChild(style);
        """, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        contentController.addUserScript(cssScript)

        config.userContentController = contentController
        config.websiteDataStore = .default()
        config.allowsAirPlayForMediaPlayback = true

        // Create standard desktop Safari user agent so Google login works seamlessly
        webView = WKWebView(frame: .zero, configuration: config)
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

    private func setupWindow() {
        let window = NSWindow(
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
        window.contentView = webView

        // Custom window delegate so closing hides the window instead of killing playback
        window.delegate = self
        self.window = window
    }

    public func showPlayerWindow() {
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            self.window?.makeKeyAndOrderFront(nil)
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
        const btn = document.querySelector('#play-pause-button') || document.querySelector('.play-pause-button');
        if (btn) btn.click();
        else {
            const v = document.querySelector('video');
            if (v) v.paused ? v.play() : v.pause();
        }
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func play() {
        let js = """
        const v = document.querySelector('video');
        if (v && v.paused) {
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click(); else v.play();
        }
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func pause() {
        let js = """
        const v = document.querySelector('video');
        if (v && !v.paused) {
            const btn = document.querySelector('#play-pause-button');
            if (btn) btn.click(); else v.pause();
        }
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
        let js = "if (document.querySelector('video')) document.querySelector('video').volume = \(volume);"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - Navigation & URL Handling
    private func isAllowedInternalURL(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return true }
        let allowedDomains = [
            "music.youtube.com",
            "youtube.com",
            "accounts.google.com",
            "google.com",
            "googleusercontent.com",
            "gstatic.com"
        ]
        return allowedDomains.contains { host == $0 || host.hasSuffix("." + $0) }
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

        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else {
            decisionHandler(.allow)
            return
        }

        if navigationAction.targetFrame == nil {
            if isAllowedInternalURL(url) {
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

    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        print("[WebViewManager] Failed provisional navigation: \(error.localizedDescription)")
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("[WebViewManager] Failed navigation: \(error.localizedDescription)")
    }

    // MARK: - WKUIDelegate
    public func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            if isAllowedInternalURL(url) {
                webView.load(navigationAction.request)
            } else {
                NSWorkspace.shared.open(url)
            }
        }
        return nil
    }

    // MARK: - WKScriptMessageHandler
    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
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

