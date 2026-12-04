#!/usr/bin/env bash
# 检测并更新 minimax-cn cask（MiniMax Code 国内版，数据源：filecdn.minimax.chat 的 latest-mac.yml）。
# 国内版与国际版是两份独立构建（CDN、bundle id、数据目录均不同），逻辑与 minimax 一致，
# 因此复用 bump-minimax.sh，仅切换 CDN 与目标 cask。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

export MINIMAX_CDN="https://filecdn.minimax.chat"
exec bash "$SCRIPT_DIR/bump-minimax.sh" "${1:-Casks/minimax-cn.rb}"
