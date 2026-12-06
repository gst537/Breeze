cask "breeze" do
  version "1.0"
  sha256 "e570837d089a49c26c9da7d1ddbaa4d17054dad86049278db794995e10d19727"

  url "https://github.com/gst537/YT_music/releases/download/v#{version}/Breeze-v#{version}-macOS.dmg"
  name "Breeze"
  desc "Native macOS YouTube Music player in Swift and SwiftUI"
  homepage "https://github.com/gst537/YT_music"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sequoia"

  app "Breeze.app"

  zap trash: [
    "~/Library/Application Support/com.breeze.music",
    "~/Library/Caches/com.breeze.music",
    "~/Library/Preferences/com.breeze.music.plist",
  ]

  caveats <<~EOS
    Breeze is ad-hoc signed without an Apple Developer ID certificate.
    Install with --no-quarantine or remove quarantine if Gatekeeper blocks launch:
      xattr -cr /Applications/Breeze.app
  EOS
end
