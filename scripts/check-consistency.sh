#!/usr/bin/env bash
# 仓库一致性与代码质检脚本（用于 CI 与本地自检）：
#  1) 检查 Casks/*.rb Ruby 语法
#  2) 检查 scripts/*.sh Bash 语法与 shellcheck（若已安装）
#  3) 校验 Casks/*.rb、scripts/bump-*.sh、autobump*.yml 的三方一致性
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

err=0

echo "==> 1. 检查 Casks Ruby 语法"
for f in Casks/*.rb; do
  ruby -c "$f" >/dev/null || err=1
done

echo "==> 2. 检查 scripts Bash 语法"
for f in scripts/*.sh; do
  bash -n "$f" || err=1
done

if command -v shellcheck >/dev/null 2>&1; then
  echo "==> 3. 运行 shellcheck"
  shellcheck -x scripts/*.sh || err=1
else
  echo "==> 3. 跳过 shellcheck（本机未安装）"
fi

echo "==> 4. 校验 Casks / bump 脚本 / workflows 一致性"
python3 - <<'PY' || err=1
import glob, os, re, sys

casks = sorted(os.path.splitext(os.path.basename(p))[0] for p in glob.glob("Casks/*.rb"))
bump_scripts = sorted(
    os.path.basename(p).removeprefix("bump-").removesuffix(".sh")
    for p in glob.glob("scripts/bump-*.sh")
)

errors = []

if not casks:
    errors.append("Casks/ 目录下没有任何 cask 文件")

for c in casks:
    if c not in bump_scripts:
        errors.append(f"Casks/{c}.rb 缺少对应的 scripts/bump-{c}.sh")

for s in bump_scripts:
    if s not in casks:
        errors.append(f"存在孤儿脚本 scripts/bump-{s}.sh（无对应 Casks/{s}.rb）")

wf_files = sorted(glob.glob(".github/workflows/autobump*.yml"))
wf_casks = set()
expected_casks = set()

for wf in wf_files:
    with open(wf, encoding="utf-8") as f:
        text = f.read()
    step_hits = re.findall(r"run-bump\.sh\s+([a-z0-9-]+)\s+bash\s+scripts/bump-\1\.sh\s+Casks/\1\.rb", text)
    wf_casks.update(step_hits)
    exp_m = re.search(r'EXPECTED_CASKS:\s*"([^"]+)"', text)
    if not exp_m:
        errors.append(f"{wf} 缺少 EXPECTED_CASKS 配置")
        continue
    exp_list = exp_m.group(1).split()
    if sorted(step_hits) != sorted(exp_list):
        errors.append(f"{wf} 的步骤清单 {sorted(step_hits)} 与 EXPECTED_CASKS {sorted(exp_list)} 不一致")
    expected_casks.update(exp_list)

if sorted(casks) != sorted(wf_casks):
    errors.append(f"Casks 清单 {sorted(casks)} 与 autobump workflows 注册清单 {sorted(wf_casks)} 不一致")

# 校验 finish-bump.sh 默认 EXPECTED_CASKS
with open("scripts/finish-bump.sh", encoding="utf-8") as f:
    fin = f.read()
m = re.search(r'EXPECTED_CASKS:-([^}]+)\}', fin)
if not m or sorted(m.group(1).split()) != sorted(casks):
    errors.append("scripts/finish-bump.sh 默认 EXPECTED_CASKS 与 Casks 清单不一致")

if errors:
    for e in errors:
        print(f"ERROR: {e}", file=sys.stderr)
    sys.exit(1)

print(f"一致性检查通过：共 {len(casks)} 个 cask ({', '.join(casks)})")
PY

exit "$err"
