#!/usr/bin/env bash
# 检测并更新 iqiyi cask（爱奇艺 macOS 客户端）。
#
# 处理说明：
#  1) 官方固定 URL（iQIYIMedia_271.dmg）原地覆写且页面版本文案常滞后，
#     以挂载后 App Bundle 的 CFBundleShortVersionString 为权威版本。
#  2) 新版 macOS 上 Homebrew 挂载该只读 DMG 会因清理 .DS_Store 失败，
#     因此挂载提取 .app、验证签名公证后用 ditto 重打成 zip 发布至 GitHub Releases。
#  3) 必须在 macOS 环境运行（依赖 hdiutil / ditto / codesign / spctl / gh）。
#
# 用法: scripts/bump-iqiyi.sh [Casks/iqiyi.rb]
# 环境变量:
#   GH_REPO   目标 GitHub 仓库（默认 nasymonk/homebrew-refill）
#   KEEP      远端保留的历史 iqiyi Release 数量（默认 2）
#   NO_COMMIT 设为 1 时跳过本地 git commit/push（CI 中由 workflow 统一提交）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/iqiyi.rb}"
GH_REPO="${GH_REPO:-nasymonk/homebrew-refill}"
KEEP="${KEEP:-2}"
PAGE="https://app.iqiyi.com/mac/player/index.html"
FALLBACK_DMG="https://static-d.iqiyi.com/ext/common/iQIYIMedia_271.dmg"
APP_NAME="爱奇艺.app"
mnt=""
dev=""

[ -f "$CASK" ] || { echo "cask not found: $CASK（请在 tap 根目录运行）" >&2; exit 1; }
command -v gh >/dev/null 2>&1 || { echo "gh CLI 未安装，无法发布 GitHub Release" >&2; exit 1; }
tmp=$(mktemp -d)

# 无交互挂载 DMG：优先常规 hdiutil，失败时回退至 -nomount + mount_hfs/mount_apfs
mount_dmg() {
  local dmg="$1" out att fs
  if out=$(hdiutil attach -nobrowse -readonly -mountrandom "$tmp" "$dmg" 2>/dev/null); then
    mnt=$(awk 'END{print $NF}' <<<"$out")
    dev=$(awk '/GUID_partition_scheme/{print $1; exit}' <<<"$out")
    [ -n "$dev" ] || dev=$(awk '/\/dev\/disk/{print $1; exit}' <<<"$out")
    compgen -G "$mnt"/*.app >/dev/null 2>&1 && return 0
  fi
  echo "常规挂载失败，改用 -nomount 回退方案" >&2
  att=$(hdiutil attach -nomount -readonly -noverify "$dmg" 2>/dev/null)
  dev=$(awk '/Apple_(HFS|APFS)/{print $1; exit}' <<<"$att")
  fs=$(awk '/Apple_(HFS|APFS)/{if($0 ~ /Apple_HFS/) print "hfs"; else print "apfs"; exit}' <<<"$att")
  [ -n "$dev" ] || { echo "DMG 附加失败: $att" >&2; return 1; }
  mnt="$tmp/mnt"
  mkdir -p "$mnt"
  if [ "$fs" = "hfs" ]; then
    /sbin/mount_hfs -o rdonly "$dev" "$mnt"
  else
    /sbin/mount_apfs -o rdonly "$dev" "$mnt"
  fi
}

cleanup() {
  [ -n "$mnt" ] && /sbin/umount "$mnt" >/dev/null 2>&1 || true
  [ -n "$dev" ] && hdiutil detach "$dev" -force >/dev/null 2>&1 || true
  rm -rf "$tmp"
}
trap cleanup EXIT

fetch_upstream() {
  local url="$1" dst="$2"
  curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors --max-time 900 \
    -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36" \
    -o "$dst" "$url"
}

# --- 1. 解析 DMG 地址（页面异常时回退到固定地址） ---
html=""
if fetch_upstream "$PAGE" "$tmp/page.html"; then
  html=$(cat "$tmp/page.html")
else
  echo "::warning::取下载页失败，回退到固定 DMG 地址" >&2
fi

dmg_url=$(grep -oE 'https://static-d\.iqiyi\.com/ext/common/iQIYIMedia_[0-9]+\.dmg' <<<"$html" | head -1 || true)
[ -n "$dmg_url" ] || dmg_url="$FALLBACK_DMG"
if ! [[ "$dmg_url" =~ ^https://static-d\.iqiyi\.com/ext/common/iQIYIMedia_[0-9]+\.dmg$ ]]; then
  echo "DMG 地址不符合官方形态，拒绝下载: $dmg_url" >&2
  exit 1
fi

cur=$(cask_get_field "$CASK" version)

# --- 2. 下载并挂载，读取权威版本号 ---
fetch_upstream "$dmg_url" "$tmp/app.dmg"
mount_dmg "$tmp/app.dmg"
app_path=$(find "$mnt" -maxdepth 1 -name '*.app' | head -1)
new_ver=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app_path/Contents/Info.plist")
[ -n "$new_ver" ] || { echo "无法从 App Bundle 读取版本" >&2; exit 1; }

cmp=$(version_compare "$new_ver" "$cur")
if [ "$cmp" -eq 0 ]; then
  if curl -fsIL --retry 2 "https://github.com/$GH_REPO/releases/download/iqiyi-v$cur/iQIYI_$cur.zip" >/dev/null 2>&1; then
    echo "already up-to-date (cask=$cur, dmg=$new_ver)"
    exit 0
  fi
  echo "current version $cur missing GitHub Release asset, publishing..."
fi
if [ "$cmp" -lt 0 ]; then
  echo "::warning::官方 DMG 版本 $new_ver 低于当前 cask 版本 $cur，已跳过（不降级）" >&2
  echo "upstream older than cask (cask=$cur, dmg=$new_ver)"
  exit 0
fi
echo "new version: $cur -> $new_ver"

# --- 3. 代码签名与公证校验 ---
codesign --verify --deep --strict "$app_path"
spctl -a -t execute "$app_path" >/dev/null

# --- 4. 提取 .app、重打包为 zip 并解压回验 ---
ditto "$app_path" "$tmp/$APP_NAME"
find "$tmp/$APP_NAME" -name '.DS_Store' -delete
/sbin/umount "$mnt" >/dev/null 2>&1 || hdiutil detach "$mnt" -force >/dev/null 2>&1
if [ -n "$dev" ]; then
  hdiutil detach "$dev" -force >/dev/null 2>&1 || true
  dev=""
fi
mnt=""

zip_name="iQIYI_$new_ver.zip"
( cd "$tmp" && ditto -c -k --keepParent "$APP_NAME" "$zip_name" )
mkdir -p "$tmp/verify"
ditto -xk "$tmp/$zip_name" "$tmp/verify"
codesign --verify --deep --strict "$tmp/verify/$APP_NAME"
sha=$(sha256_file "$tmp/$zip_name")
echo "zip sha256=$sha"

# --- 5. 发布至 GitHub Releases 并滚动保留最近 KEEP 个历史版本 ---
tag="iqiyi-v$new_ver"
if gh release view "$tag" --repo "$GH_REPO" >/dev/null 2>&1; then
  gh release upload "$tag" "$tmp/$zip_name" --repo "$GH_REPO" --clobber
else
  gh release create "$tag" "$tmp/$zip_name" \
    --repo "$GH_REPO" \
    --title "iQIYI $new_ver" \
    --notes "Repackaged iQIYI macOS app bundle (sha256: $sha)."
fi

# 回验公开下载地址 HTTP 200（GitHub CDN 刚发布偶发连接重置，需加 --retry-all-errors）
release_url="https://github.com/$GH_REPO/releases/download/$tag/$zip_name"
curl -fsIL --retry 5 --retry-delay 5 --retry-all-errors "$release_url" >/dev/null
echo "published: $release_url"

# 仅保留最近 KEEP 个 iqiyi-v* Release（删除旧 Release 及对应 tag）
old_tags=$(gh release list --repo "$GH_REPO" --limit 50 --json tagName,createdAt \
  -q '[.[] | select(.tagName | startswith("iqiyi-v"))] | sort_by(.createdAt) | reverse | .['"$KEEP"':] | .[].tagName' || true)
for old_tag in $old_tags; do
  [ -n "$old_tag" ] || continue
  gh release delete "$old_tag" --repo "$GH_REPO" --cleanup-tag --yes || true
done

# --- 6. 更新 Cask ---
cask_set_field "$CASK" version "$new_ver"
cask_set_field "$CASK" sha256 "$sha"
echo "bumped $cur -> $new_ver"

# --- 7. 本机手动执行时自动提交；CI 使用 NO_COMMIT=1 交由 workflow 统一提交 ---
if [ "${NO_COMMIT:-0}" != "1" ]; then
  git add "$CASK"
  if git diff --cached --quiet; then
    echo "no git change"
  else
    git config user.name >/dev/null 2>&1 || git config user.name "refill-autobump"
    git config user.email >/dev/null 2>&1 || git config user.email "refill-autobump@users.noreply.github.com"
    git commit -m "chore(autobump): update iqiyi to $new_ver" >/dev/null
    git push 2>/dev/null && echo "committed & pushed" || echo "已本地 commit（push 失败可手动处理）" >&2
  fi
fi
