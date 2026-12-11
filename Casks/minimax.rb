cask "minimax" do
  version "3.1.25"

  # MiniMax Code 国际版（官方仅发布 arm64 构建），版本与 sha256 由 scripts/bump-minimax.sh 自动同步
  # 国内版为独立构建，见 cask "minimax-cn"
  sha256 "468ffe38b5db15c5c6c7a47303f6ee93921f3bddf44dc28f2194df7bd6aa1bef"

  url "https://file.cdn.minimax.io/public/minimax-agent-prod/release/MiniMax%20Code-#{version}-arm64.dmg"
  name "MiniMax Code"
  desc "Desktop AI agent for coding and office work"
  homepage "https://code.minimax.io/"

  livecheck do
    url "https://file.cdn.minimax.io/public/minimax-agent-prod/release/latest-mac.yml"
    strategy :electron_builder
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :monterey

  # 与国内版共用 "MiniMax Code.app" 文件名，改名安装以便两者共存
  app "MiniMax Code.app", target: "MiniMax Code Global.app"

  uninstall quit: "com.minimax.agent"

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.minimax.agent.sfl*",
    "~/Library/Application Support/MiniMax Agent",
    "~/Library/Caches/com.minimax.agent.ShipIt",
    "~/Library/Logs/MiniMax Agent",
    "~/Library/Preferences/com.minimax.agent.plist",
  ]
end
