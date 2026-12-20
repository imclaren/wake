cask "wake" do
  version "0.2.1"
  sha256 "dcd1884437856ae1739d26e88be5e21660870f0e8d2e84bf1321d54613c3f1e6"

  url "https://wake.calmapps.com/releases/macos/wake-#{version}-macos.dmg"
  name "wake"
  desc "Prevents sleep, even with the lid closed"
  homepage "https://wake.calmapps.com/"

  livecheck do
    url "https://wake.calmapps.com/releases/appcast.xml"
    strategy :sparkle
  end

  auto_updates true
  depends_on macos: :ventura

  app "wake.app"

  uninstall quit: "com.calmapps.wake"

  zap trash: [
    "~/Library/Application Support/wake",
    "~/Library/Caches/com.calmapps.wake",
    "~/Library/HTTPStorages/com.calmapps.wake",
    "~/Library/Preferences/com.calmapps.wake.plist",
  ]
end
