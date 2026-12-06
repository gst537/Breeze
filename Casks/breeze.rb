cask "breeze" do
  version "1.1.0"
  sha256 "cf9d3f3ee81793431701ca1da35cd0544a02f935dac61dd2c337443f1cfee8e7"

  url "https://github.com/gst537/Breeze/releases/download/v#{version}/Breeze-v#{version}-macOS.dmg"
  name "Breeze"
  desc "Native macOS YouTube Music player in Swift and SwiftUI"
  homepage "https://github.com/gst537/Breeze"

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
