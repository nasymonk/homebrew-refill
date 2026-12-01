#!/usr/bin/env bash
# 检测并更新 qoder-cn cask（Qoder 国内版，数据源：static.qoder.com.cn 的 latest-mac.yml）。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/qoder-cn.rb}"
YML_URL="https://static.qoder.com.cn/qoder-app/releases/latest-mac.yml"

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

# --- 2. 解析 arm64 zip 地址并推导 intel zip ---
arm_url=$(grep -oE 'https://[^ ]+Qoder-CN-mac-arm64\.zip' <<<"$yml" | head -1 || true)
if [ -z "$arm_url" ]; then
  arm_url="https://static.qoder.com.cn/qoder-app/releases/${new_ver}/Qoder-CN-mac-arm64.zip"
fi

intel_url="${arm_url/Qoder-CN-mac-arm64.zip/Qoder-CN-mac-x64.zip}"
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

# 防御校验：本地计算的 arm64 摘要需与 yml 声明一致
yml_sha=$(awk '/url:.*Qoder-CN-mac-arm64\.zip/{f=1;next} f && /sha256:/{print $2; exit}' <<<"$yml")
if [ -n "$yml_sha" ] && [ "$arm_sha" != "$yml_sha" ]; then
  echo "arm zip sha256 mismatch: local=$arm_sha yml=$yml_sha" >&2
  exit 1
fi

# --- 4. 提取 .app 名称并核对 Info.plist 版本 ---
app_name=$(extract_app_name "$tmp/arm.zip")
unzip -o -q "$tmp/arm.zip" "$app_name/Contents/Info.plist" -d "$tmp"
bundle_ver=$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb")).get("CFBundleShortVersionString",""))' "$tmp/$app_name/Contents/Info.plist" 2>/dev/null || true)
if [ -n "$bundle_ver" ] && [ "$bundle_ver" != "$new_ver" ]; then
  echo "::warning::Info.plist 版本 ($bundle_ver) 与 YAML 版本 ($new_ver) 不一致，保持 YAML 版本以匹配下载路径"
fi

# --- 5. 更新 Cask ---
cask_set_field "$CASK" version "$new_ver"
cask_set_field "$CASK" app "$app_name"
cask_set_arch_sha256 "$CASK" "$arm_sha" "$intel_sha"

echo "bumped $cur_ver -> $new_ver (app: $app_name)"
echo "arm_url=$arm_url"
echo "intel_url=$intel_url"
echo "arm_sha=$arm_sha"
echo "intel_sha=$intel_sha"
