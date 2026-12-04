#!/usr/bin/env bash
# 检测并更新 minimax cask（MiniMax Code 国际版，数据源：file.cdn.minimax.io 的 latest-mac.yml）。
# 国内版为独立构建（不同 CDN / bundle id），由 scripts/bump-minimax-cn.sh 复用本脚本、换 CDN 执行。
# 官方只发布 arm64 桌面端，故本仓按需只收录 Apple 芯片版本。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/minimax.rb}"
# 国际版走 file.cdn.minimax.io，国内版由 bump-minimax-cn.sh 覆盖为 filecdn.minimax.chat
BASE_URL="${MINIMAX_CDN:-https://file.cdn.minimax.io}/public/minimax-agent-prod/release"
YML_URL="$BASE_URL/latest-mac.yml"

# --- 1. 获取并解析 latest-mac.yml ---
yml=$(curl -fsSL --retry 3 --retry-delay 10 --max-time 30 "$YML_URL")

new_ver=$(grep -m1 '^version:' <<<"$yml" | sed -E 's/^version: *//' | tr -d '\r"' || true)
if [ -z "$new_ver" ]; then
  echo "failed to parse version from $YML_URL" >&2
  exit 1
fi

cur_ver=$(cask_get_field "$CASK" version)
if [ "$new_ver" = "$cur_ver" ]; then
  echo "already up-to-date ($cur_ver)"
  exit 0
fi

# --- 2. 从清单中取 arm64 DMG 文件名并拼接下载地址 ---
# 清单里的 url 字段带空格（如 "MiniMax Code-3.1.23-arm64.dmg"），需整行取出后再编码
arm_file=$(grep -oE 'url: *MiniMax Code-[^ ]*-arm64\.dmg' <<<"$yml" | head -1 | sed -E 's/^url: *//' || true)
if [ -z "$arm_file" ]; then
  echo "arm64 dmg not found in $YML_URL (naming scheme changed?)" >&2
  exit 1
fi

# 文件名内应包含新版本号，防止清单与文件名不同步时静默写入错误地址
if [[ "$arm_file" != *"$new_ver"* ]]; then
  echo "::warning::arm64 dmg filename ($arm_file) 与 YAML 版本 ($new_ver) 不一致，按文件名地址继续"
fi

arm_url="$BASE_URL/$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$arm_file")"
if ! curl -fsSI --retry 2 --max-time 30 "$arm_url" >/dev/null; then
  echo "arm64 dmg not reachable: $arm_url" >&2
  exit 1
fi

# --- 3. 下载并校验（sha256 写入 cask，sha512 与清单交叉验证） ---
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL --retry 2 --max-time 900 -o "$tmp/arm.dmg" "$arm_url"

arm_sha=$(sha256_file "$tmp/arm.dmg")

# 清单声明的是 base64 编码的 sha512，用于确认下载内容与官方发布一致
yml_sha512=$(awk -v f="$arm_file" 'index($0, "url: " f) {found=1; next} found && /sha512:/ {print $2; exit}' <<<"$yml")
if [ -n "$yml_sha512" ]; then
  local_sha512=$(openssl dgst -sha512 -binary "$tmp/arm.dmg" | openssl base64 -A)
  if [ "$local_sha512" != "$yml_sha512" ]; then
    echo "arm64 dmg sha512 mismatch: local=$local_sha512 yml=$yml_sha512" >&2
    exit 1
  fi
else
  echo "::warning::latest-mac.yml 未提供 $arm_file 的 sha512，跳过交叉校验"
fi

# --- 4. 更新 Cask ---
cask_set_field "$CASK" version "$new_ver"
cask_set_field "$CASK" sha256 "$arm_sha"

echo "bumped $cur_ver -> $new_ver"
echo "arm_url=$arm_url"
echo "arm_sha=$arm_sha"
