cask "buhocleaner" do
  version "1.19.3"
  sha256 "3d7f28b570985bfa246c0d6b24bd2b732dcb016546706ceecc6fa6ae99f9701e"

  # 下载地址带构建号且由 Sparkle appcast 驱动，由 scripts/bump-buhocleaner.sh 自动同步 version / url / sha256
  url "https://pub-assets1.drbuho.com/buhocleaner/releases/buhocleaner.dmg"
  name "BuhoCleaner"
  desc "Mac cleaner and optimizer"
  homepage "https://www.drbuho.com/buhocleaner"

  livecheck do
    url "https://www.drbuho.com/buho-public-files/buhocleaner/appcast.xml"
    # 默认 :sparkle 会返回 "短版本,构建号"；cask 仅跟踪短版本号
    strategy :sparkle do |items|
      items.map(&:short_version)
    end
  end

  app "BuhoCleaner.app"

  uninstall quit: "com.drbuho.BuhoCleaner"

  zap trash: [
    "~/Library/Application Support/com.drbuho.BuhoCleaner",
    "~/Library/Caches/com.drbuho.BuhoCleaner",
    "~/Library/HTTPStorages/com.drbuho.BuhoCleaner",
    "~/Library/Preferences/com.drbuho.BuhoCleaner.plist",
    "~/Library/Preferences/com.drbuho.BuhoCleaner.StatusBarMenu.plist",
    "~/Library/Saved Application State/com.drbuho.BuhoCleaner.savedState",
  ]
end
