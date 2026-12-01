#!/usr/bin/env bash
# 检测并更新 qoder-ide cask（Qoder IDE 1.x 系列，数据源：官方应用内更新接口）。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/qoder-ide.rb}"
UPDATE_API="https://center.qoder.sh/algo/api/update/darwin-arm64/stable/latest"

# --- 1. 查询官方更新接口 ---
api_json=$(curl -fsSL --retry 3 --retry-delay 15 --retry-all-errors --max-time 30 "$UPDATE_API?version=0.0.0")

parsed=$(API_JSON="$api_json" python3 - <<'PY'
import json, os

data = json.loads(os.environ["API_JSON"])
print(data.get("name") or "")
print(data.get("url") or "")
print(data.get("sha256hash") or "")
PY
)

new_ver=$(sed -n '1p' <<<"$parsed")
arm_url=$(sed -n '2p' <<<"$parsed")
arm_sha_api=$(sed -n '3p' <<<"$parsed")

if [ -z "$new_ver" ] || [ -z "$arm_url" ]; then
  echo "failed to parse update API response: $api_json" >&2
  exit 1
fi

cur_ver=$(cask_get_field "$CASK" version)
if [ "$new_ver" = "$cur_ver" ]; then
  echo "already up-to-date ($cur_ver)"
  exit 0
fi

# --- 2. 推导 x64 zip 地址并探活 ---
intel_url="${arm_url/Qoder-darwin-arm64.zip/Qoder-darwin-x64.zip}"
if ! curl -fsSI --retry 2 --max-time 30 "$intel_url" >/dev/null; then
  echo "intel zip not reachable: $intel_url" >&2
  exit 1
fi

# --- 3. 下载双架构 zip 并校验 sha256 ---
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL --retry 2 --max-time 600 -o "$tmp/arm.zip" "$arm_url"
curl -fsSL --retry 2 --max-time 600 -o "$tmp/intel.zip" "$intel_url"

arm_sha=$(sha256_file "$tmp/arm.zip")
intel_sha=$(sha256_file "$tmp/intel.zip")

if [ -n "$arm_sha_api" ] && [ "$arm_sha" != "$arm_sha_api" ]; then
  echo "arm zip sha256 mismatch: local=$arm_sha api=$arm_sha_api" >&2
  exit 1
fi

# --- 4. 提取 .app 名称并更新 Cask ---
app_name=$(extract_app_name "$tmp/arm.zip")

cask_set_field "$CASK" version "$new_ver"
cask_set_field "$CASK" app "$app_name"
cask_set_arch_sha256 "$CASK" "$arm_sha" "$intel_sha"

echo "bumped $cur_ver -> $new_ver (app: $app_name)"
echo "arm_url=$arm_url"
echo "intel_url=$intel_url"
echo "arm_sha=$arm_sha"
echo "intel_sha=$intel_sha"
