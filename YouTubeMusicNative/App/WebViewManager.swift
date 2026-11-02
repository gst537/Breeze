import Foundation
import WebKit
import AppKit

public final class WebViewManager: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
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
                volume: 1.0
            };

            function postState() {
                if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.ytmBridge) {
                    window.webkit.messageHandlers.ytmBridge.postMessage(JSON.stringify(currentState));
                }
            }

            function getBestArtwork(arr) {
                if (!arr || !arr.length) return '';
                return arr[arr.length - 1].src || '';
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
                            postState();
                        }
                    },
                    configurable: true
                });
            }

            // Hook HTML5 Video
            function hookVideo() {
                const video = document.querySelector('video');
                if (!video) {
                    setTimeout(hookVideo, 800);
                    return;
                }

                function extractDOM() {
                    const titleEl = document.querySelector('ytmusic-player-bar .title') || document.querySelector('.content-info-wrapper .title');
                    const bylineEl = document.querySelector('ytmusic-player-bar .byline') || document.querySelector('.content-info-wrapper .byline');
                    const imgEl = document.querySelector('ytmusic-player-bar .image') || document.querySelector('#thumbnail img');

                    if (!currentState.title && titleEl && titleEl.textContent) currentState.title = titleEl.textContent.trim();
                    if (!currentState.artist && bylineEl && bylineEl.textContent) currentState.artist = bylineEl.textContent.trim();
                    if (!currentState.artworkUrl && imgEl && imgEl.src) currentState.artworkUrl = imgEl.src;
                }

                video.addEventListener('play', () => {
                    currentState.isPlaying = true;
                    currentState.currentTime = video.currentTime;
                    currentState.duration = video.duration || 0;
                    extractDOM();
                    postState();
                });

                video.addEventListener('pause', () => {
                    currentState.isPlaying = false;
                    currentState.currentTime = video.currentTime;
                    postState();
                });

                video.addEventListener('timeupdate', () => {
                    currentState.currentTime = video.currentTime;
                    currentState.duration = video.duration || 0;
                    currentState.isPlaying = !video.paused;
                    postState();
                });

                video.addEventListener('volumechange', () => {
                    currentState.volume = video.volume;
                    postState();
                });

                extractDOM();
                currentState.isPlaying = !video.paused;
                currentState.currentTime = video.currentTime;
                currentState.duration = video.duration || 0;
                postState();
            }

            hookVideo();

            // Periodic DOM fallback
            setInterval(() => {
                const video = document.querySelector('video');
                if (video) {
                    const isPlaying = !video.paused;
                    if (isPlaying !== currentState.isPlaying) {
                        currentState.isPlaying = isPlaying;
                        currentState.currentTime = video.currentTime;
                        currentState.duration = video.duration || 0;
                        postState();
                    }
                }
            }, 1500);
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
        const btn = document.querySelector('.next-button') || document.querySelector('#right-controls .next-button');
        if (btn) btn.click();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    public func previous() {
        let js = """
        const btn = document.querySelector('.previous-button') || document.querySelector('#right-controls .previous-button');
        if (btn) btn.click();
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
