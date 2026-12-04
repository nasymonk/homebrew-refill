#!/usr/bin/env bash
# 汇总 run-bump.sh 记录的各 cask 结果并写入 GitHub Step Summary；
# 若任一预期 cask 缺失或失败，以非零退出码结束，使本次 autobump 清晰标红。
set -uo pipefail

EXPECTED="${EXPECTED_CASKS:-buhocleaner iqiyi minimax minimax-cn qoder-cn qoder-ide}"

summary="${BUMP_SUMMARY:-${RUNNER_TEMP:-/tmp}/bump-summary.md}"
out="${GITHUB_STEP_SUMMARY:-/dev/stdout}"

touch "$summary"
for name in $EXPECTED; do
  grep -qE "^\| $name \|" "$summary" || \
    printf '| %s | FAIL | 无结果（step 超时或被跳过） |\n' "$name" >> "$summary"
done

{
  echo "## Autobump 巡检结果"
  echo
  echo "| Cask | 状态 | 详情 |"
  echo "| :--- | :---: | :--- |"
  if [ -s "$summary" ]; then
    cat "$summary"
  else
    echo "| (无) | FAIL | 没有任何 bump 记录，请检查 workflow 步骤 |"
  fi
} >> "$out"

if [ ! -s "$summary" ] || grep -qE '\| FAIL' "$summary"; then
  echo "存在失败的 cask bump，详见 Job Summary" >&2
  exit 1
fi

echo "全部 cask 与上游一致或已升级"
