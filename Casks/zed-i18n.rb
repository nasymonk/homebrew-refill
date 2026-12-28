cask "zed-i18n" do
  version "1.33.0-i18n.1"

  # Zed i18n（社区维护的 Zed 汉化版，14 语言单包），版本与校验值由 scripts/bump-zed-i18n.sh 同步
  on_arm do
    sha256 "007089a32cf227af69f418b86a0dee51c2cd72b5a9725941e163ae274c3f19af"

    url "https://github.com/LI-NA/zed-i18n/releases/download/v#{version}/Zed-i18n-macos-aarch64.dmg"
  end
  on_intel do
    sha256 "ee1c90441e3b0b7f841d463199227ad23918c5159fcf303fce59b72353dcbe0c"

    url "https://github.com/LI-NA/zed-i18n/releases/download/v#{version}/Zed-i18n-macos-x86_64.dmg"
  end

  name "Zed i18n"
  desc "Localized build of the Zed editor"
  homepage "https://github.com/LI-NA/zed-i18n"

  livecheck do
    url "https://github.com/LI-NA/zed-i18n"
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :monterey

  app "Zed i18n.app"
  binary "#{appdir}/Zed i18n.app/Contents/MacOS/cli", target: "zed-i18n"

  uninstall quit: "dev.zed-i18n.Zed"

  zap trash: [
    "~/.config/zed",
    "~/.local/state/Zed",
    "~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/dev.zed-i18n.zed.sfl*",
    "~/Library/Application Support/Zed",
    "~/Library/Caches/Zed",
    "~/Library/Caches/dev.zed-i18n.Zed",
    "~/Library/HTTPStorages/dev.zed-i18n.Zed",
    "~/Library/Logs/Zed",
    "~/Library/Preferences/dev.zed-i18n.Zed.plist",
    "~/Library/Saved Application State/dev.zed-i18n.Zed.savedState",
  ]
end
