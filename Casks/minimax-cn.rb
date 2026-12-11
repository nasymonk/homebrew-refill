cask "minimax-cn" do
  version "3.1.25"

  # MiniMax Code 国内版（官方仅发布 arm64 构建），版本与 sha256 由 scripts/bump-minimax-cn.sh 自动同步
  # 国际版为独立构建（bundle id 与数据目录均不同），见 cask "minimax"
  sha256 "2235639fa0abb102ee0cd7392f02abb10533e03f4c7ddf3829df1488f7654d15"

  url "https://filecdn.minimax.chat/public/minimax-agent-prod/release/MiniMax%20Code-#{version}-arm64.dmg"
  name "MiniMax Code CN"
  desc "Desktop AI agent for coding and office work (China edition)"
  homepage "https://code.minimax.cn/"

  livecheck do
    url "https://filecdn.minimax.chat/public/minimax-agent-prod/release/latest-mac.yml"
    strategy :electron_builder
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :monterey

  # 与国际版共用 "MiniMax Code.app" 文件名，改名安装以便两者共存
  app "MiniMax Code.app", target: "MiniMax Code CN.app"

  uninstall quit: "com.minimax.agent.cn"

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.minimax.agent.cn.sfl*",
    "~/Library/Application Support/MiniMax",
    "~/Library/Caches/com.minimax.agent.cn.ShipIt",
    "~/Library/Logs/MiniMax",
    "~/Library/Preferences/com.minimax.agent.cn.plist",
  ]
end
