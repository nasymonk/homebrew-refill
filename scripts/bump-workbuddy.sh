#!/usr/bin/env bash
# Bump the workbuddy cask（腾讯 WorkBuddy）via 官方 /v2/update 接口。
# 只维护 arm64：接口与下载均直连官方，经 GitHub runner 完成，不走 ACS。
# url 尾部带 8 位构建标记（随构建变化），故 version / build / sha256 一并改写；
# sha256 以实际下载文件计算为准（不依赖接口的 sha256hash 字段）。
set -euo pipefail

CASK="${1:-Casks/workbuddy.rb}"
API="https://www.codebuddy.cn/v2/update?platform=workbuddy-darwin-arm64"
UA="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"

jget() { python3 -c 'import json,sys; print(json.load(sys.stdin)["'"$2"'"])' <<<"$1"; }

# --- 1. 查询 arm64 更新接口（runner 直连）---
api=$(curl -fsSL --retry 3 --retry-delay 15 --retry-all-errors --max-time 30 -A "$UA" "$API")

new_ver=$(jget "$api" version)
new_url=$(jget "$api" url)
api_sha=$(jget "$api" sha256hash 2>/dev/null || true)

if [ -z "$new_ver" ] || [ -z "$new_url" ]; then
  echo "failed to parse update API response" >&2
  exit 1
fi

# 打印上游实际返回，便于日后从 CI 日志直接发现"接口给旧版"这类灰度偏差；
# 同时打印接口摘要，与本地实算值对比（仅诊断，不作为写入依据）。
echo "upstream API: version=$new_ver url=$new_url sha256hash=$api_sha"

cur_ver=$(grep -m1 'version "' "$CASK" | sed -E 's/.*version "([^"]+)".*/\1/')

# --- 2. 版本未变 → 跳过 ---
if [ "$new_ver" = "$cur_ver" ]; then
  echo "already up-to-date ($cur_ver)"
  exit 0
fi

# --- 3. 从 url 提取构建标记，并校验与 cask 的 url 模板一致 ---
new_build=$(sed -E 's/.*-([0-9a-f]{8})\.zip$/\1/' <<<"$new_url")
if [ "$new_build" = "$new_url" ] || [ ${#new_build} -ne 8 ]; then
  echo "failed to extract build tag from $new_url" >&2
  exit 1
fi

expect="https://download.codebuddy.cn/workbuddy/saas/darwin-arm64/WorkBuddy-darwin-arm64-${new_ver}-${new_build}.zip"
if [ "$new_url" != "$expect" ]; then
  echo "::warning::upstream url pattern changed, cask url template needs manual review" >&2
  echo "  got=$new_url expect=$expect" >&2
  exit 1
fi

# --- 4. 下载 arm64 zip 到本地，计算 sha256 / 读取包内 .app 名（仅此一个架构）---
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL --retry 2 --max-time 900 -A "$UA" -o "$tmp/app.zip" "$new_url"
new_sha=$(shasum -a 256 "$tmp/app.zip" | cut -d' ' -f1)
app_name=$(unzip -Z1 "$tmp/app.zip" | grep -oE '^[^/]+\.app' | head -1 || true)
if [ -z "$app_name" ]; then
  echo "failed to locate .app inside arm64 zip" >&2
  exit 1
fi
if [ -n "$api_sha" ] && [ "$new_sha" != "$api_sha" ]; then
  echo "::warning::接口 sha256hash ($api_sha) 与实算 ($new_sha) 不一致，以实算为准" >&2
fi
echo "upstream sha256 (calculated): $new_sha app=$app_name"

# --- 5. 改写 cask（单架构：顶层 version / sha256 / url / app）---
sed -i.bak -E \
  -e "s|^  version \"[^\"]+\"|  version \"$new_ver\"|" \
  -e "s|^  sha256 \"[^\"]+\"|  sha256 \"$new_sha\"|" \
  -e "s|^  url \"[^\"]+\"|  url \"$new_url\"|" \
  -e "s|^  app \"[^\"]+\"|  app \"$app_name\"|" \
  "$CASK" && rm -f "$CASK.bak"

actual_url=$(grep -m1 '^  url "' "$CASK" | sed -E 's/^  url "([^"]+)".*/\1/')
if [ "$actual_url" != "$new_url" ]; then
  echo "下载 url 未改写成功 (期望 $new_url，实际 $actual_url)" >&2
  exit 1
fi

echo "bumped $cur_ver -> $new_ver (build: $new_build, app: $app_name)"
echo "sha256=$new_sha"
