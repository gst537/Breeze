/**
 * interceptor.js (Main World Script)
 * Runs directly in music.youtube.com context.
 * Hooks navigator.mediaSession, observes <video> element, and executes playback commands.
 */

(function () {
    'use strict';

    if (window.__ytmCompanionInjected) return;
    window.__ytmCompanionInjected = true;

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

    let lastSentTime = 0;
    const TIME_UPDATE_INTERVAL_MS = 500;

    function dispatchState(force = false) {
        const now = Date.now();
        if (!force && now - lastSentTime < TIME_UPDATE_INTERVAL_MS) {
            return;
        }
        lastSentTime = now;

        window.dispatchEvent(new CustomEvent('YTM_STATE_CHANGED', {
            detail: JSON.stringify(currentState)
        }));
    }

    // Helper: Find highest resolution artwork
    function getBestArtworkUrl(artworkArray) {
        if (!artworkArray || !artworkArray.length) return '';
        // Last item in the array is typically the highest resolution (512x512)
        const last = artworkArray[artworkArray.length - 1];
        return last.src || '';
    }

    // Hook navigator.mediaSession.metadata
    function hookMediaSession() {
        if (!navigator.mediaSession) return;

        let originalMetadata = navigator.mediaSession.metadata;

        Object.defineProperty(navigator.mediaSession, 'metadata', {
            get() {
                return originalMetadata;
            },
            set(newMetadata) {
                originalMetadata = newMetadata;
                if (newMetadata) {
                    currentState.title = newMetadata.title || '';
                    currentState.artist = newMetadata.artist || '';
                    currentState.album = newMetadata.album || '';
                    currentState.artworkUrl = getBestArtworkUrl(newMetadata.artwork);
                    dispatchState(true);
                }
            },
            configurable: true,
            enumerable: true
        });

        if (originalMetadata) {
            currentState.title = originalMetadata.title || '';
            currentState.artist = originalMetadata.artist || '';
            currentState.album = originalMetadata.album || '';
            currentState.artworkUrl = getBestArtworkUrl(originalMetadata.artwork);
            dispatchState(true);
        }
    }

    // Hook HTML5 Video/Audio Element
    function hookVideoElement() {
        const video = document.querySelector('video');
        if (!video) {
            setTimeout(hookVideoElement, 1000);
            return;
        }

        function extractFromDOM() {
            const titleEl = document.querySelector('ytmusic-player-bar .title') ||
                            document.querySelector('.content-info-wrapper .title');
            const bylineEl = document.querySelector('ytmusic-player-bar .byline') ||
                             document.querySelector('.content-info-wrapper .byline');
            const imgEl = document.querySelector('ytmusic-player-bar .image') ||
                          document.querySelector('#thumbnail img');

            if (!currentState.title && titleEl && titleEl.textContent && titleEl.textContent.trim()) {
                currentState.title = titleEl.textContent.trim();
            }
            if (!currentState.artist && bylineEl && bylineEl.textContent && bylineEl.textContent.trim()) {
                currentState.artist = bylineEl.textContent.trim();
            }
            if (!currentState.artworkUrl && imgEl && imgEl.src) {
                currentState.artworkUrl = imgEl.src;
            }
        }

        video.addEventListener('play', () => {
            currentState.isPlaying = true;
            currentState.currentTime = video.currentTime;
            currentState.duration = video.duration || 0;
            extractFromDOM();
            dispatchState(true);
        });

        video.addEventListener('pause', () => {
            currentState.isPlaying = false;
            currentState.currentTime = video.currentTime;
            dispatchState(true);
        });

        video.addEventListener('timeupdate', () => {
            currentState.currentTime = video.currentTime;
            currentState.duration = video.duration || 0;
            currentState.isPlaying = !video.paused;
            dispatchState(false);
        });

        video.addEventListener('durationchange', () => {
            currentState.duration = video.duration || 0;
            dispatchState(true);
        });

        video.addEventListener('volumechange', () => {
            currentState.volume = video.volume;
            dispatchState(false);
        });

        // Initial sync
        currentState.isPlaying = !video.paused;
        currentState.currentTime = video.currentTime;
        currentState.duration = video.duration || 0;
        currentState.volume = video.volume;
        dispatchState(true);
    }

    // Handle commands received from Content Script
    function handleCommand(command) {
        const video = document.querySelector('video');
        const playPauseBtn = document.querySelector('#play-pause-button') ||
                             document.querySelector('.play-pause-button') ||
                             document.querySelector('ytmusic-player-bar #play-pause-button');
        const nextBtn = document.querySelector('.next-button') ||
                        document.querySelector('#right-controls .next-button');
        const prevBtn = document.querySelector('.previous-button') ||
                        document.querySelector('#right-controls .previous-button');

        switch (command.action) {
            case 'togglePlay':
                if (playPauseBtn) {
                    playPauseBtn.click();
                } else if (video) {
                    video.paused ? video.play() : video.pause();
                }
                break;

            case 'play':
                if (video && video.paused) {
                    if (playPauseBtn) playPauseBtn.click();
                    else video.play();
                }
                break;

            case 'pause':
                if (video && !video.paused) {
                    if (playPauseBtn) playPauseBtn.click();
                    else video.pause();
                }
                break;

            case 'next':
                if (nextBtn) {
                    nextBtn.click();
                }
                break;

            case 'previous':
                if (prevBtn) {
                    prevBtn.click();
                }
                break;

            case 'seek':
                if (video && typeof command.value === 'number') {
                    video.currentTime = Math.max(0, Math.min(command.value, video.duration || command.value));
                    currentState.currentTime = video.currentTime;
                    dispatchState(true);
                }
                break;

            case 'setVolume':
                if (video && typeof command.value === 'number') {
                    video.volume = Math.max(0, Math.min(command.value, 1.0));
                    currentState.volume = video.volume;
                    dispatchState(true);
                }
                break;

            default:
                console.warn('[YTM Companion] Unknown command:', command);
        }
    }

    // Listen for commands dispatched from content.js
    window.addEventListener('YTM_COMMAND', (event) => {
        if (!event.detail) return;
        try {
            const command = typeof event.detail === 'string' ? JSON.parse(event.detail) : event.detail;
            handleCommand(command);
        } catch (e) {
            console.error('[YTM Companion] Error handling command:', e);
        }
    });

    // Initialize
    hookMediaSession();
    hookVideoElement();

    // Fallback periodic DOM check in case YouTube Music re-instantiates the video element
    setInterval(() => {
        const video = document.querySelector('video');
        if (video) {
            const playing = !video.paused;
            if (playing !== currentState.isPlaying) {
                currentState.isPlaying = playing;
                currentState.currentTime = video.currentTime;
                currentState.duration = video.duration || 0;
                dispatchState(true);
            }
        }
    }, 2000);
})();
