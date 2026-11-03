import SwiftUI
import WebKit
import AppKit

public struct WebViewRepresentable: NSViewRepresentable {
    public let webView: WKWebView

    public init(webView: WKWebView = WebViewManager.shared.webView) {
        self.webView = webView
    }

    public func makeNSView(context: Context) -> WKWebView {
        // Keep web view fully functional for audio streaming while 100% visually invisible
        webView.alphaValue = 0.0001
        return webView
    }

    public func updateNSView(_ nsView: WKWebView, context: Context) {
        nsView.alphaValue = 0.0001
    }
}


