#!/usr/bin/env bash
# 检测并更新 zed-i18n cask（LI-NA/zed-i18n 社区汉化版 Zed）。
# 数据源：GitHub Releases API（/releases/latest 自动排除 draft 与 pre-release）+ release 内 SHA256SUMS.txt。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/zed-i18n.rb}"
REPO="LI-NA/zed-i18n"
API_URL="https://api.github.com/repos/$REPO/releases/latest"

# --- 1. 查询最新 release ---
curl_args=(-fsSL --retry 3 --retry-delay 10 --retry-all-errors --max-time 30
  -H "Accept: application/vnd.github+json")
if [ -n "${GITHUB_TOKEN:-}" ]; then
  curl_args+=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi
release_json=$(curl "${curl_args[@]}" "$API_URL")

parsed=$(RELEASE_JSON="$release_json" python3 - <<'PY'
import json, os

data = json.loads(os.environ["RELEASE_JSON"])
assets = {a.get("name"): a.get("browser_download_url") for a in data.get("assets") or []}
print(data.get("tag_name") or "")
print(assets.get("SHA256SUMS.txt") or "")
print(assets.get("Zed-i18n-macos-aarch64.dmg") or "")
print(assets.get("Zed-i18n-macos-x86_64.dmg") or "")
PY
)

tag=$(sed -n '1p' <<<"$parsed")
sums_url=$(sed -n '2p' <<<"$parsed")
arm_url=$(sed -n '3p' <<<"$parsed")
intel_url=$(sed -n '4p' <<<"$parsed")

new_ver="${tag#v}"
if [ -z "$new_ver" ] || [ -z "$sums_url" ] || [ -z "$arm_url" ] || [ -z "$intel_url" ]; then
  echo "failed to parse release metadata: $release_json" >&2
  exit 1
fi

cur_ver=$(cask_get_field "$CASK" version)
if [ "$new_ver" = "$cur_ver" ]; then
  echo "already up-to-date ($cur_ver)"
  exit 0
fi

# --- 2. 下载 SHA256SUMS.txt 并解析双架构 DMG 校验值 ---
sums=$(curl -fsSL --retry 3 --retry-delay 10 --retry-all-errors --max-time 60 "$sums_url")

sha_of() {
  awk -v f="$1" '$2 == f {print $1}' <<<"$sums"
}

arm_sha=$(sha_of "Zed-i18n-macos-aarch64.dmg")
intel_sha=$(sha_of "Zed-i18n-macos-x86_64.dmg")
if [ -z "$arm_sha" ] || [ -z "$intel_sha" ]; then
  echo "failed to find macOS DMG checksums in $sums_url" >&2
  exit 1
fi

# --- 3. 更新 Cask ---
cask_set_field "$CASK" version "$new_ver"
cask_set_arch_sha256 "$CASK" "$arm_sha" "$intel_sha"

echo "bumped $cur_ver -> $new_ver"
echo "arm_url=$arm_url"
echo "intel_url=$intel_url"
echo "arm_sha=$arm_sha"
echo "intel_sha=$intel_sha"
