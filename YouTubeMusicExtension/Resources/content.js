/**
 * content.js (Isolated Content Script)
 * Bridges music.youtube.com with the native Swift companion app via WebSocket.
 */

(function () {
    'use strict';

    const WS_URL = 'ws://127.0.0.1:49152';
    let socket = null;
    let reconnectDelay = 1000;
    const MAX_RECONNECT_DELAY = 10000;
    let cachedLatestState = null;

    // 1. Inject interceptor.js into Main World
    function injectInterceptor() {
        try {
            const script = document.createElement('script');
            script.src = (typeof browser !== 'undefined' ? browser : chrome).runtime.getURL('interceptor.js');
            script.onload = function () {
                this.remove();
            };
            (document.head || document.documentElement).appendChild(script);
        } catch (e) {
            console.error('[YTM Companion Content] Failed to inject interceptor script:', e);
        }
    }

    // 2. WebSocket Connection Manager
    function connectWebSocket() {
        if (socket && (socket.readyState === WebSocket.CONNECTING || socket.readyState === WebSocket.OPEN)) {
            return;
        }

        try {
            socket = new WebSocket(WS_URL);

            socket.onopen = () => {
                reconnectDelay = 1000;
                console.log('[YTM Companion] Connected to Native Mac App WebSocket');

                // If we have state cached while disconnected, send it immediately
                if (cachedLatestState) {
                    sendPayload(cachedLatestState);
                }
            };

            socket.onmessage = (event) => {
                try {
                    // Forward inbound commands to interceptor.js via custom DOM event
                    window.dispatchEvent(new CustomEvent('YTM_COMMAND', {
                        detail: event.data
                    }));
                } catch (err) {
                    console.error('[YTM Companion] Error processing inbound message:', err);
                }
            };

            socket.onclose = () => {
                scheduleReconnect();
            };

            socket.onerror = (err) => {
                // Socket error will trigger onclose automatically
                socket.close();
            };
        } catch (e) {
            scheduleReconnect();
        }
    }

    function scheduleReconnect() {
        socket = null;
        setTimeout(() => {
            connectWebSocket();
            reconnectDelay = Math.min(reconnectDelay * 1.5, MAX_RECONNECT_DELAY);
        }, reconnectDelay);
    }

    function sendPayload(jsonString) {
        if (socket && socket.readyState === WebSocket.OPEN) {
            socket.send(jsonString);
        }
    }

    // 3. Listen for state updates from interceptor.js
    window.addEventListener('YTM_STATE_CHANGED', (event) => {
        if (!event.detail) return;
        cachedLatestState = event.detail;
        sendPayload(event.detail);
    });

    // Start injection and connection
    injectInterceptor();
    connectWebSocket();
})();
