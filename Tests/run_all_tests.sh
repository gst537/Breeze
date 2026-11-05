#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." >/dev/null 2>&1 && pwd )"
cd "$DIR"

echo "================================================================="
echo "Regenerating Xcode project & building Debug for test execution..."
echo "================================================================="
xcodegen generate
xcodebuild -scheme YouTubeMusicNative -configuration Debug build -quiet

DERIVED_DATA=$(ls -d /Users/tarungs/Library/Developer/Xcode/DerivedData/YouTubeMusicNative-*/Build/Products/Debug 2>/dev/null | head -n 1)
if [ -z "$DERIVED_DATA" ]; then
    echo "Error: DerivedData products directory not found."
    exit 1
fi

DYLIB="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS/YouTubeMusicNative.debug.dylib"
RPATH="$DERIVED_DATA/YouTubeMusicNative.app/Contents/MacOS"

echo "Using build products at: $DERIVED_DATA"
echo ""

echo ">>> [1/11] Running Milestone 2 Empirical Tests..."
swiftc -parse-as-library -sdk $(xcrun --show-sdk-path) \
  YouTubeMusicNative/Networking/ProtocolModels.swift \
  YouTubeMusicNative/Networking/LocalWebSocketServer.swift \
  YouTubeMusicNative/Playback/NowPlayingManager.swift \
  YouTubeMusicNative/Hotkeys/GlobalHotkeyManager.swift \
  YouTubeMusicNative/Menus/MenuManager.swift \
  YouTubeMusicNative/Notifications/NotificationManager.swift \
  YouTubeMusicNative/MiniPlayer/MiniPlayerWindowController.swift \
  YouTubeMusicNative/MiniPlayer/MiniPlayerView.swift \
  YouTubeMusicNative/App/HapticsManager.swift \
  YouTubeMusicNative/Views/MiniEqualizerView.swift \
  YouTubeMusicNative/Views/ArtworkImageView.swift \
  YouTubeMusicNative/Views/ScrubberView.swift \
  YouTubeMusicNative/Views/ZenStageView.swift \
  YouTubeMusicNative/Views/WebViewRepresentable.swift \
  YouTubeMusicNative/Views/ColorExtractor.swift \
  YouTubeMusicNative/Views/FluidAuroraMeshView.swift \
  YouTubeMusicNative/Views/AppleMusicTopBarView.swift \
  YouTubeMusicNative/DynamicIsland/NotchGeometry.swift \
  YouTubeMusicNative/DynamicIsland/NotchShape.swift \
  YouTubeMusicNative/DynamicIsland/DynamicIslandView.swift \
  YouTubeMusicNative/DynamicIsland/AtollDynamicIslandView.swift \
  YouTubeMusicNative/DynamicIsland/DynamicIslandWindowController.swift \
  YouTubeMusicNative/Views/MainWindowView.swift \
  YouTubeMusicNative/Models/MusicCatalogModels.swift \
  YouTubeMusicNative/Auth/AuthManager.swift \
  YouTubeMusicNative/Auth/GoogleSignInSheetView.swift \
  YouTubeMusicNative/Views/NativeLyricsDrawerView.swift \
  YouTubeMusicNative/Views/ExtendedNowPlayingStageView.swift \
  YouTubeMusicNative/Views/AppleMusicFullscreenStageView.swift \
  YouTubeMusicNative/Services/CatalogService.swift \
  YouTubeMusicNative/Views/NativeSidebarView.swift \
  YouTubeMusicNative/Views/NativeCatalogView.swift \
  YouTubeMusicNative/Views/AppleMusicPlayerBarView.swift \
  YouTubeMusicNative/Lyrics/LyricsManager.swift \
  YouTubeMusicNative/Views/LyricsStageView.swift \
  YouTubeMusicNative/Views/AuroraVisualizerView.swift \
  YouTubeMusicNative/QuickSearch/QuickSearchManager.swift \
  YouTubeMusicNative/QuickSearch/QuickSearchView.swift \
  YouTubeMusicNative/QuickSearch/QuickSearchModalView.swift \
  YouTubeMusicNative/QuickSearch/QuickSearchWindowController.swift \
  YouTubeMusicNative/App/WebViewManager.swift \
  YouTubeMusicNative/App/AppState.swift \
  YouTubeMusicNative/Services/CookieSyncManager.swift \
  YouTubeMusicNative/Services/YTMusicClient.swift \
  YouTubeMusicNative/Services/InnerTubeModels.swift \
  YouTubeMusicNative/Services/PlayerService.swift \
  YouTubeMusicNative/ViewModels/HomeViewModel.swift \
  YouTubeMusicNative/ViewModels/SearchViewModel.swift \
  YouTubeMusicNative/ViewModels/LibraryViewModel.swift \
  YouTubeMusicNative/Views/Search/InPageSearchView.swift \
  YouTubeMusicNative/Views/MenuBar/StatusItemView.swift \
  YouTubeMusicNative/Views/MenuBar/PopoverPlayerView.swift \
  YouTubeMusicNative/Views/MenuBar/MenuBarPopoverView.swift \
  YouTubeMusicNative/Views/MenuBar/MenuBarStatusController.swift \
  Tests/EmpiricalTests/Milestone2EmpiricalTests.swift \
  -o /tmp/m2_runner
/tmp/m2_runner

echo ""
echo ">>> [2/11] Running Milestone 3 Empirical Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone3EmpiricalTests.swift -o /tmp/m3_test
/tmp/m3_test

echo ""
echo ">>> [3/11] Running Milestone 3 Challenger Empirical Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone3ChallengerEmpiricalTests.swift -o /tmp/m3_challenger_empirical
/tmp/m3_challenger_empirical

echo ""
echo ">>> [4/11] Running Milestone 3 Challenger Adversarial Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone3ChallengerTests.swift -o /tmp/m3_challenger
/tmp/m3_challenger

echo ""
echo ">>> [5/11] Running Milestone 4 Consolidated E2E Smoke Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone4ConsolidatedSmokeTests.swift -o /tmp/m4_smoke
/tmp/m4_smoke

echo ""
echo ">>> [6/11] Running Milestone 4 Challenger Stress & Concurrency Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone4ChallengerStressTests.swift -o /tmp/m4_challenger_stress
/tmp/m4_challenger_stress

echo ""
echo ">>> [7/11] Running Milestone 4 Challenger 2 Adversarial Stress Suite..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone4Challenger2StressTests.swift -o /tmp/m4_challenger2_stress
/tmp/m4_challenger2_stress

echo ""
echo ">>> [8/11] Running Milestone 5 Zen Mode & Spotlight Quick Search Suite..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone5ZenAndQuickSearchTests.swift -o /tmp/m5_zen_search
/tmp/m5_zen_search

echo ""
echo ">>> [9/11] Running Milestone 6 Zen Stage, Synced Lyrics & Smart Search Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone6PlaybackAndSmartSearchTests.swift -o /tmp/m6_playback_search
/tmp/m6_playback_search

echo ""
echo ">>> [10/11] Running Milestone 7 Apple Music Desktop UI & Dynamic Island Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone7AppleMusicAndDynamicIslandTests.swift -o /tmp/m7_apple_music
/tmp/m7_apple_music

echo ""
echo ">>> [11/11] Running Milestone 8 Atoll Dynamic Island Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone8AtollDynamicIslandTests.swift -o /tmp/m8_atoll_island
/tmp/m8_atoll_island

echo ""
echo ">>> [12/13] Running Milestone 9 Kaset Architecture & Native UI Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone9KasetArchitectureTests.swift -o /tmp/m9_kaset_tests
/tmp/m9_kaset_tests

echo ""
echo ">>> [13/14] Running Milestone 10 Thumbnails & Playable Audio Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone10ThumbnailsAndPlaybackTests.swift -o /tmp/m10_thumbnails_audio
/tmp/m10_thumbnails_audio

echo ""
echo ">>> [14/15] Running Milestone 11 Full Apple Music Stage & Auth Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone11AppleMusicStageAndAuthTests.swift -o /tmp/m11_stage_auth
/tmp/m11_stage_auth

echo ""
echo ">>> [15/16] Running Milestone 12 Extended Player & Live Fixes Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone12ExtendedPlayerAndLiveFixesTests.swift -o /tmp/m12_extended_player
/tmp/m12_extended_player

echo ""
echo ">>> [16/18] Running Milestone 1 Dynamic Island Adversarial Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone1DynamicIslandAdversarialTests.swift -o /tmp/m1_dynamic_island_adversarial
/tmp/m1_dynamic_island_adversarial

echo ""
echo ">>> [17/18] Running Milestone 13 Kaset Polish & Haptics Tests..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone13KasetPolishAndHapticsTests.swift -o /tmp/m13_kaset_polish
/tmp/m13_kaset_polish

echo ""
echo ">>> [18/18] Running Milestone 14 Comprehensive E2E Empirical Test Suite..."
swiftc -parse-as-library -I "$DERIVED_DATA" "$DYLIB" -Xlinker -rpath -Xlinker "$RPATH" \
  Tests/EmpiricalTests/Milestone14E2ETestSuite.swift -o /tmp/m14_e2e_tests
/tmp/m14_e2e_tests

echo ""
echo "================================================================="
echo "ALL TEST SUITES PASSED CLEANLY (18/18 GREEN)"
echo "================================================================="


