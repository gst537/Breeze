/**
 * background.js (Safari Extension Background Service Worker)
 * Connects to the native macOS Menu Bar app over WebSocket.
 * Free of page-level Mixed Content and CSP restrictions.
 */

const WS_URL = 'ws://127.0.0.1:49152';
let socket = null;
let reconnectDelay = 1000;
const MAX_RECONNECT = 8000;
let cachedLatestState = null;

const api = typeof browser !== 'undefined' ? browser : chrome;

function updateBadge(connected) {
    try {
        if (api.action) {
            if (connected) {
                api.action.setBadgeText({ text: 'ON' });
                api.action.setBadgeBackgroundColor({ color: '#22c55e' });
            } else {
                api.action.setBadgeText({ text: '' });
            }
        }
    } catch (_) {}
}

function connect() {
    if (socket && (socket.readyState === WebSocket.CONNECTING || socket.readyState === WebSocket.OPEN)) {
        return;
    }

    try {
        socket = new WebSocket(WS_URL);

        socket.onopen = () => {
            console.log('[YTM Background] Connected to Mac Menu Bar WebSocket!');
            reconnectDelay = 1000;
            updateBadge(true);

            if (cachedLatestState) {
                socket.send(cachedLatestState);
            }
        };

        socket.onmessage = (event) => {
            console.log('[YTM Background] Inbound command from Swift:', event.data);
            api.tabs.query({ url: '*://music.youtube.com/*' }, (tabs) => {
                for (const tab of tabs) {
                    if (tab.id) {
                        api.tabs.sendMessage(tab.id, {
                            type: 'COMMAND',
                            data: event.data
                        }).catch(() => {});
                    }
                }
            });
        };

        socket.onclose = () => {
            updateBadge(false);
            scheduleReconnect();
        };

        socket.onerror = (e) => {
            console.warn('[YTM Background] WebSocket error:', e);
            try { socket.close(); } catch (_) {}
        };
    } catch (e) {
        scheduleReconnect();
    }
}

function scheduleReconnect() {
    socket = null;
    setTimeout(() => {
        connect();
        reconnectDelay = Math.min(reconnectDelay * 1.5, MAX_RECONNECT);
    }, reconnectDelay);
}

function sendToSocket(data) {
    if (socket && socket.readyState === WebSocket.OPEN) {
        socket.send(data);
    } else {
        cachedLatestState = data;
        connect();
    }
}

// Receive state updates from content.js
api.runtime.onMessage.addListener((message, sender, sendResponse) => {
    if (message && message.type === 'STATE_UPDATE') {
        cachedLatestState = message.data;
        sendToSocket(message.data);
        sendResponse({ status: 'relayed' });
    }
    return true;
});

// Start connection
connect();

