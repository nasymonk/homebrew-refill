#!/usr/bin/env bash
# 检测并更新 buhocleaner cask（数据源：官方 Sparkle appcast）。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/lib.sh"

CASK="${1:-Casks/buhocleaner.rb}"
FEED="https://www.drbuho.com/buho-public-files/buhocleaner/appcast.xml"

xml=$(curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors --max-time 30 "$FEED")
if [ -z "$xml" ]; then
  echo "empty appcast response from $FEED" >&2
  exit 1
fi

# 按 <item> 粒度解析，同时兼容 Sparkle 属性式与子元素式版本号，确保版本号与下载链接同源。
# 存在多个 item 时按构建号（sparkle:version）优先、短版本号次之取最新。
parsed=$(APPCAST_XML="$xml" python3 - <<'PY'
import os, re, sys
import xml.etree.ElementTree as ET

SPARKLE_NS = "http://www.andymatuschak.org/xml-namespaces/sparkle"
root = ET.fromstring(os.environ["APPCAST_XML"])

def attr_or_child(item, enc, local_name):
    qname = f"{{{SPARKLE_NS}}}{local_name}"
    val = enc.attrib.get(qname)
    if val:
        return val.strip()
    elem = item.find(qname)
    if elem is not None and elem.text:
        return elem.text.strip()
    return ""

cands = []
for item in root.findall(".//item"):
    enc = item.find("enclosure")
    if enc is None:
        continue
    url = (enc.attrib.get("url") or "").strip()
    short_ver = attr_or_child(item, enc, "shortVersionString")
    build = attr_or_child(item, enc, "version")
    ver = short_ver or build
    if not (url and ver):
        continue
    build_num = int(build) if build.isdigit() else -1
    ver_parts = tuple(int(p) for p in re.findall(r"\d+", ver))
    cands.append((build_num, ver_parts, ver, url))

if not cands:
    sys.exit("no usable <item> with enclosure in appcast")

best = max(cands)
if len(cands) > 1:
    print(f"::warning::appcast 包含 {len(cands)} 个 item，取 b{best[0]} ({best[2]})", file=sys.stderr)
print(best[2])
print(best[3])
PY
)

new_ver=$(head -1 <<<"$parsed")
new_url=$(tail -1 <<<"$parsed")

if [ -z "$new_ver" ] || [ -z "$new_url" ]; then
  echo "failed to parse appcast (ver='$new_ver' url='$new_url')" >&2
  exit 1
fi

cur_ver=$(cask_get_field "$CASK" version)
cur_url=$(cask_get_field "$CASK" url)
cur_sha=$(cask_get_field "$CASK" sha256)

if [ "$cur_ver" = "$new_ver" ] && [ "$cur_url" = "$new_url" ]; then
  # 上游会在版本号不变时覆盖同一文件；通过 Last-Modified 与 cask 提交时间比较，
  # 平时只发 HEAD 请求，发现文件更新后再下载并刷新校验值。
  last_modified=$(curl -fsSI --retry 2 --max-time 30 -H 'Cache-Control: no-cache' "$new_url" \
    | awk 'tolower($1) == "last-modified:" {sub(/\r$/, ""); sub(/^[^:]*:[[:space:]]*/, ""); print; exit}' || true)
  if [ -n "$last_modified" ]; then
    remote_mtime=$(python3 - "$last_modified" <<'PY' || true
import sys
from email.utils import parsedate_to_datetime

try:
    print(int(parsedate_to_datetime(sys.argv[1]).timestamp()))
except (TypeError, ValueError, OverflowError):
    pass
PY
)
    cask_mtime=$(git log -1 --format=%ct -- "$CASK" 2>/dev/null || echo 0)
    if [ -n "$remote_mtime" ] && [ "$remote_mtime" -le "${cask_mtime:-0}" ]; then
      echo "already up-to-date ($cur_ver)"
      exit 0
    fi
  fi
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL --retry 2 --max-time 600 -H 'Cache-Control: no-cache' -o "$tmp/app.dmg" "$new_url"
sha=$(sha256_file "$tmp/app.dmg")

if [ "$cur_ver" = "$new_ver" ] && [ "$cur_url" = "$new_url" ] && [ "$cur_sha" = "$sha" ]; then
  echo "already up-to-date ($cur_ver)"
  exit 0
fi

cask_set_field "$CASK" version "$new_ver"
cask_set_field "$CASK" sha256 "$sha"
cask_set_field "$CASK" url "$new_url"

echo "bumped $cur_ver -> $new_ver"
echo "url=$new_url"
echo "sha256=$sha"
