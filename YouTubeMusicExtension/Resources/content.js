/**
 * content.js (Isolated Content Script)
 * Relays player state to background.js and delivers commands to interceptor.js.
 */

(function () {
    'use strict';

    const api = typeof browser !== 'undefined' ? browser : chrome;
    console.log('[YTM Companion] Content script active on music.youtube.com');

    // 1. Relay state changes from interceptor.js to background.js
    window.addEventListener('YTM_STATE_CHANGED', (event) => {
        if (!event.detail) return;
        try {
            api.runtime.sendMessage({
                type: 'STATE_UPDATE',
                data: event.detail
            }).catch(() => {});
        } catch (_) {}
    });

    // 2. Relay playback commands from background.js to interceptor.js
    api.runtime.onMessage.addListener((message) => {
        if (message && message.type === 'COMMAND') {
            window.dispatchEvent(new CustomEvent('YTM_COMMAND', {
                detail: message.data
            }));
        }
    });
})();
