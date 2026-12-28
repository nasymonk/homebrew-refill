<div align="center">

# Refill

**给 Homebrew 续杯 — 补齐官方 `homebrew-cask` 缺失的 macOS 应用**

[![CI](https://img.shields.io/github/actions/workflow/status/nasymonk/homebrew-refill/ci.yml?label=CI&style=flat-square)](https://github.com/nasymonk/homebrew-refill/actions/workflows/ci.yml)
[![Autobump](https://img.shields.io/github/actions/workflow/status/nasymonk/homebrew-refill/autobump.yml?label=Autobump&style=flat-square)](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump.yml)
[![Autobump iQIYI](https://img.shields.io/github/actions/workflow/status/nasymonk/homebrew-refill/autobump-iqiyi.yml?label=iQIYI&style=flat-square)](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump-iqiyi.yml)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)

</div>

```bash
brew tap nasymonk/refill
brew install --cask <cask>
```

> 只做官方补集，不重复造轮子。一旦官方 `homebrew-cask` 收录，即刻下线迁移。

## Casks

| Cask | 软件 | 架构 | 说明 |
| :--- | :--- | :---: | :--- |
| `buhocleaner` | [BuhoCleaner](https://www.drbuho.com/buhocleaner) | Universal | Mac 清理与优化工具 |
| `iqiyi` | [爱奇艺](https://app.iqiyi.com/mac/player/index.html) | Universal | 视频客户端（CI 验签重打包 ZIP，修复只读 DMG 安装失败） |
| `minimax` | [MiniMax Code](https://code.minimax.io/) | arm64 | 桌面端 AI 编程与办公助手（国际版，官方仅发布 Apple 芯片版） |
| `minimax-cn` | [MiniMax Code CN](https://code.minimax.cn/) | arm64 | 同上国内版，独立构建（bundle id 与数据目录均不同），可并存 |
| `qoder-ide` | [Qoder IDE](https://qoder.com/) | arm64 / Intel | Qoder IDE 1.x 版本线 |
| `zed-i18n` | [Zed i18n](https://github.com/LI-NA/zed-i18n) | arm64 / Intel | Zed 编辑器社区汉化版（14 语言单包，可切换界面语言） |

## 常用命令

```bash
brew trust nasymonk/refill            # Homebrew 4.x+ 首次添加建议执行
brew upgrade --cask <cask>            # 升级单个应用
brew install --cask --force <cask>    # 接管 /Applications 中已有同名应用
brew uninstall --cask --zap <cask>    # 深度卸载并清理残留
```

## 已迁移至官方源

| 原 Cask | 官方 Cask | 迁移命令 |
| :--- | :--- | :--- |
| `deepseek-harness` | [`deepseek-harness`](https://formulae.brew.sh/cask/deepseek-harness) | `brew uninstall --cask nasymonk/refill/deepseek-harness && brew install --cask deepseek-harness` |
| `qoder` | [`qoder`](https://formulae.brew.sh/cask/qoder) | `brew uninstall --cask nasymonk/refill/qoder && brew install --cask qoder` |
| `qoder-cn` | [`qoder-cn`](https://formulae.brew.sh/cask/qoder-cn) | `brew uninstall --cask nasymonk/refill/qoder-cn && brew install --cask qoder-cn` |
| `workbuddy` | [`workbuddy-cn`](https://formulae.brew.sh/cask/workbuddy-cn) | `brew uninstall --cask workbuddy && brew install --cask workbuddy-cn` |

<details>
<summary><strong>自动化巡检与安全校验</strong></summary>

- **直链型**（`buhocleaner`、`minimax`、`minimax-cn`、`qoder-ide`、`zed-i18n`）：[`autobump.yml`](.github/workflows/autobump.yml) 在 `ubuntu-latest` 每 15 分钟直连官方源校验版本与 SHA-256，安装时直接走官方直链。
- **重打包型**（`iqiyi`）：[`autobump-iqiyi.yml`](.github/workflows/autobump-iqiyi.yml) 在 `macos-latest` 拉取官方 DMG，读取 `CFBundleShortVersionString` 并通过 `codesign` / `spctl` 校验后重打为 ZIP 托管镜像。
- **持续质检**：[`ci.yml`](.github/workflows/ci.yml) 在每次 Push / PR 运行 [`scripts/check-consistency.sh`](scripts/check-consistency.sh)，校验 Ruby/Bash 语法、ShellCheck 与清单一致性。

</details>

<details>
<summary><strong>Mac App Store 专属应用（非 Cask）</strong></summary>

仅上架 Mac App Store 的应用受限于 DRM 与 Homebrew Cask 沙箱机制，建议直接使用 [`mas`](https://github.com/mas-cli/mas) 安装：

| 软件 | 说明 | 安装命令 |
| :--- | :--- | :--- |
| AndroMeld | Mac 与 Android 跨端协同（macOS 15+） | `mas get 6762439757` |

</details>

---

<div align="center">

[贡献指南](CONTRIBUTING.md) · [推荐软件](https://github.com/nasymonk/homebrew-refill/issues/new?template=software_request.yml) · [问题反馈](https://github.com/nasymonk/homebrew-refill/issues/new?template=bug_report.yml) · [MIT License](LICENSE)

<sub>所收录软件的版权与商标均归各自所有者所有。</sub>

</div>
