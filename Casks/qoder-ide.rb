cask "qoder-ide" do
  version "1.42.1"

  # Qoder IDE（1.x 版本线，区别于全新 Qoder 0.x 平台），由 scripts/bump-qoder-ide.sh 同步版本与校验值
  on_arm do
    sha256 "1bfe5f9e72bb180af5b4ba4a7adebd0c6400998505e7d3d1be1facb76a63182c"

    url "https://qoder-ide.oss-accelerate.aliyuncs.com/release/#{version}/Qoder-darwin-arm64.zip"
  end
  on_intel do
    sha256 "0e25d32f79871785edebb84b4fc438b4c3925424ad73f9c7a15ddfed18944c51"

    url "https://qoder-ide.oss-accelerate.aliyuncs.com/release/#{version}/Qoder-darwin-x64.zip"
  end

  name "Qoder IDE"
  desc "Agentic coding IDE from Alibaba"
  homepage "https://qoder.com/"

  livecheck do
    url "https://center.qoder.sh/algo/api/update/darwin-arm64/stable/latest?version=0.0.0"
    regex(/"name":"(\d+(?:\.\d+)+)"/i)
  end

  auto_updates true

  app "Qoder IDE.app"

  uninstall quit: "com.qoder.ide"

  zap trash: [
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/com.qoder.ide.sfl*",
    "~/Library/Application Support/Qoder",
    "~/Library/Caches/com.qoder.ide",
    "~/Library/Caches/com.qoder.ide.ShipIt",
    "~/Library/Caches/Qoder",
    "~/Library/HTTPStorages/com.qoder.ide",
    "~/Library/HTTPStorages/com.qoder.ide.binarycookies",
    "~/Library/HTTPStorages/Qoder",
    "~/Library/LaunchAgents/com.qoder.ide.ShipIt.plist",
    "~/Library/Preferences/ByHost/com.qoder.ide.ShipIt.*.plist",
    "~/Library/Preferences/com.qoder.ide.plist",
    "~/Library/Preferences/Qoder.plist",
    "~/Library/Saved Application State/com.qoder.ide.savedState",
  ]
end
