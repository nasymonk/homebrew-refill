cask "iqiyi" do
  version "17.11.1"
  sha256 "24c4dfa0a3e46b8b5602199bfecce7b6a24387e281cb688005c85526aa4a299b"

  # 官方为固定 URL 原地覆写的只读 DMG，在新版 macOS 上 Homebrew 暂存清理 .DS_Store 会失败；
  # 由 CI macOS runner（scripts/bump-iqiyi.sh）直连官方校验签名后重打为 zip，托管于本仓 GitHub Releases。
  url "https://github.com/nasymonk/homebrew-refill/releases/download/iqiyi-v#{version}/iQIYI_#{version}.zip"
  name "爱奇艺"
  name "iQIYI"
  desc "Video streaming player"
  homepage "https://app.iqiyi.com/mac/player/index.html"

  # 页面静态版本文案可能滞后于 DMG 内 App Bundle，实际巡检以 Info.plist 中的 CFBundleShortVersionString 为准
  livecheck do
    url "https://app.iqiyi.com/mac/player/index.html"
    regex(/meta-macos.*?computer-download-meta-ver">\s*v?(\d+(?:\.\d+)+)/im)
    strategy :page_match
  end

  app "爱奇艺.app"

  uninstall quit: "com.iqiyi.player"

  zap trash: [
    "~/Library/Application Scripts/com.iqiyi.player",
    "~/Library/Application Scripts/com.iqiyi.player.QYUserNotification",
    "~/Library/Containers/com.iqiyi.player",
    "~/Library/Containers/com.iqiyi.player.QYUserNotification",
    "~/Library/Preferences/com.iqiyi.player.plist",
    "~/Library/Saved Application State/com.iqiyi.player.savedState",
  ]
end
