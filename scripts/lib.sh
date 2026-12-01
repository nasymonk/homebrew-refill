#!/usr/bin/env bash
# 公共工具函数库：供 scripts/bump-*.sh 复用，屏蔽 macOS / Linux 工具差异，
# 并用行首锚定 + 断言的方式安全读写 Cask 文件。

# 计算文件的 SHA-256 校验值（自动兼容 Linux sha256sum 与 macOS shasum）
sha256_file() {
  local file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  else
    shasum -a 256 "$file" | awk '{print $1}'
  fi
}

# 读取 Cask 顶层字段（两空格缩进，如 version / url / sha256 / app）
cask_get_field() {
  local cask="$1" field="$2"
  python3 - "$cask" "$field" <<'PY'
import re, sys

path, field = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8") as f:
    text = f.read()

m = re.search(rf'^  {re.escape(field)} "([^"]+)"', text, re.MULTILINE)
if not m:
    sys.exit(f"failed to read field '{field}' from {path}")
print(m.group(1))
PY
}

# 改写 Cask 顶层字段（仅替换首个两空格缩进匹配，未命中时报错）
cask_set_field() {
  local cask="$1" field="$2" value="$3"
  python3 - "$cask" "$field" "$value" <<'PY'
import re, sys

path, field, value = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding="utf-8") as f:
    text = f.read()

pattern = rf'^(  {re.escape(field)} )"[^"]+"'
updated, count = re.subn(pattern, lambda m: f'{m.group(1)}"{value}"', text, count=1, flags=re.MULTILINE)
if count != 1:
    sys.exit(f"failed to update field '{field}' in {path}")

with open(path, "w", encoding="utf-8") as f:
    f.write(updated)
PY
}

# 改写双架构 Cask 中 on_arm / on_intel 块各自的 sha256（缺一即报错）
cask_set_arch_sha256() {
  local cask="$1" arm_sha="$2" intel_sha="$3"
  python3 - "$cask" "$arm_sha" "$intel_sha" <<'PY'
import re, sys

path, arm_sha, intel_sha = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding="utf-8") as f:
    lines = f.readlines()

blk = None
hits = {"arm": 0, "intel": 0}
out = []
for line in lines:
    if re.search(r'^\s*on_arm\s+do\b', line):
        blk = "arm"
    elif re.search(r'^\s*on_intel\s+do\b', line):
        blk = "intel"
    elif blk and re.search(r'^\s*sha256\s+"[^"]+"', line):
        sha = arm_sha if blk == "arm" else intel_sha
        line = re.sub(r'sha256\s+"[^"]+"', f'sha256 "{sha}"', line, count=1)
        hits[blk] += 1
        blk = None
    out.append(line)

if hits["arm"] != 1 or hits["intel"] != 1:
    sys.exit(f"failed to update arch sha256 in {path} (hits={hits})")

with open(path, "w", encoding="utf-8") as f:
    f.writelines(out)
PY
}

# 从 zip 包中提取顶层 .app 名称
extract_app_name() {
  local zip_file="$1"
  local app_name
  app_name=$(unzip -Z1 "$zip_file" | grep -oE '^[^/]+\.app' | head -1 || true)
  if [ -z "$app_name" ]; then
    echo "failed to locate .app inside $zip_file" >&2
    return 1
  fi
  printf '%s\n' "$app_name"
}

# 按点分数字段安全比较版本号：输出 -1 (v1 < v2)、0 (v1 == v2) 或 1 (v1 > v2)
version_compare() {
  python3 - "$1" "$2" <<'PY'
import re, sys

def parse(v: str) -> list[int]:
    return [int(x) for x in re.findall(r"\d+", v)]

a, b = parse(sys.argv[1]), parse(sys.argv[2])
n = max(len(a), len(b))
a.extend([0] * (n - len(a)))
b.extend([0] * (n - len(b)))
print(-1 if a < b else (1 if a > b else 0))
PY
}
