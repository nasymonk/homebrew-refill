cask "buhocleaner" do
  version "1.19.4"
  sha256 "1246154c126649802407aabc3bedbc10259eb88c01c1c39cf40a6d706dab0504"

  # 上游 appcast 使用可变直链；脚本同步 version / url / sha256，并检测同版本文件被覆盖的情况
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
