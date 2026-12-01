cask "qoder-cn" do
  version "0.5.21"

  # Qoder 国内版（static.qoder.com.cn 为官方发布源，版本与 sha256 由 scripts/bump-qoder-cn.sh 自动同步）
  on_arm do
    sha256 "dde2f66eff2c1d45a114aba0dc6e26fb49134a7b13f0bf53f12c30b2fdcf1a8b"

    url "https://static.qoder.com.cn/qoder-app/releases/#{version}/Qoder-CN-mac-arm64.zip"
  end
  on_intel do
    sha256 "2ebe0c2faf348ccbfa61753d9d84a5209955ee382c2bdd5c05e73526db1afd39"

    url "https://static.qoder.com.cn/qoder-app/releases/#{version}/Qoder-CN-mac-x64.zip"
  end

  name "Qoder CN"
  desc "Agentic coding platform from Alibaba (China edition)"
  homepage "https://qoder.com.cn/"

  livecheck do
    url "https://static.qoder.com.cn/qoder-app/releases/latest-mac.yml"
    strategy :yaml do |yaml|
      yaml["version"]
    end
  end

  auto_updates true
  depends_on macos: :monterey

  app "Qoder CN.app"

  uninstall quit: "com.qodercn.app"

  # ~/.qoder-cn、~/.qmind/.qoder-cn、~/Documents/QoderCN 属用户工作数据，按惯例不纳入 zap
  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.qodercn.app.sfl*",
    "~/Library/Application Support/com.qodercn.app.stable",
    "~/Library/Caches/com.qodercn.app",
    "~/Library/Preferences/com.qodercn.app.plist",
    "~/Library/Preferences/com.qodercn.installer.plist",
    "~/Library/Saved Application State/com.qodercn.app.savedState",
  ]
end
