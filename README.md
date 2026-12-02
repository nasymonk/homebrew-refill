<div align="center">

# Homebrew Refill

**精选第三方 Homebrew Tap — 补齐官方 `homebrew-cask` 的空白与缺失**

[![CI](https://github.com/nasymonk/homebrew-refill/actions/workflows/ci.yml/badge.svg)](https://github.com/nasymonk/homebrew-refill/actions/workflows/ci.yml)
[![Autobump](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump.yml/badge.svg)](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump.yml)
[![Autobump iQIYI](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump-iqiyi.yml/badge.svg)](https://github.com/nasymonk/homebrew-refill/actions/workflows/autobump-iqiyi.yml)
[![macOS](https://img.shields.io/badge/platform-macOS-lightgrey.svg)](https://brew.sh)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

</div>

---

**Refill** 是一个面向 macOS 的自动化 Homebrew Cask Tap，专门收录以下三类应用：

- 官方 `homebrew-cask` 尚未收录的优质 macOS 应用；
- 官方仅收录单一版本，但仍需独立维护的中文版或旧版本线；
- 官方分发包因只读 DMG 结构等问题在新版 macOS 上无法直接通过 Homebrew 安装的应用。

本仓库坚持 **「只做官方补集、不重复造轮子」** 原则：一旦某款应用被官方 `homebrew-cask` 正式收录且质量一致，Refill 会及时将其下线并提供迁移指引。

## 快速开始

### 添加 Tap

```bash
brew tap nasymonk/refill
brew trust nasymonk/refill   # Homebrew 4.x+ 首次添加第三方 Tap 建议执行
```

### 常用命令

```bash
# 安装应用
brew install --cask <cask>

# 升级单个或全部应用
brew upgrade --cask <cask>
brew update && brew upgrade

# 强制接管 /Applications 中已手动安装的同名应用
brew install --cask --force <cask>

# 深度卸载并清理 Library 残留文件
brew uninstall --cask --zap <cask>
```

## 已收录软件

| Cask | 软件名称 | 架构支持 | 更新通道 | 说明 |
| :--- | :--- | :---: | :--- | :--- |
| `buhocleaner` | [BuhoCleaner](https://www.drbuho.com/buhocleaner) | Universal | Sparkle Appcast | macOS 系统清理与优化工具（官方仅收录 `buholaunchpad`） |
| `iqiyi` | [爱奇艺](https://app.iqiyi.com/mac/player/index.html) | Universal | CI 签名校验重打包镜像 | 官方只读 DMG 在新版 macOS 上无法直接挂载安装，由 CI 校验公证后重打为 ZIP |
| `qoder-cn` | [Qoder CN](https://qoder.com.cn/) | Apple Silicon / Intel | `latest-mac.yml` | Qoder 国内版（官方 `qoder` 仅对应国际版） |
| `qoder-ide` | [Qoder IDE](https://qoder.com/) | Apple Silicon / Intel | 官方更新接口 | Qoder IDE 1.x 版本线（区别于官方 `qoder` 0.x 全新形态） |

## 已迁移至官方源

以下应用已由官方 `homebrew-cask` 正式收录，Refill 不再重复维护。已安装旧 Cask 的用户建议按下方命令平滑迁移至官方源：

| 原 Cask | 官方 Cask | 迁移命令 |
| :--- | :--- | :--- |
| `deepseek-harness` | [`deepseek-harness`](https://formulae.brew.sh/cask/deepseek-harness) | `brew uninstall --cask nasymonk/refill/deepseek-harness && brew install --cask deepseek-harness` |
| `qoder` | [`qoder`](https://formulae.brew.sh/cask/qoder) | `brew uninstall --cask nasymonk/refill/qoder && brew install --cask qoder` |
| `workbuddy` | [`workbuddy-cn`](https://formulae.brew.sh/cask/workbuddy-cn) | `brew uninstall --cask workbuddy && brew install --cask workbuddy-cn` |

## 自动化架构

所有 Cask 均由 GitHub Actions 自动巡检上游、校验完整性并提交更新，全程公开可审计：

- **直链巡检流水线**（[`.github/workflows/autobump.yml`](.github/workflows/autobump.yml)）
  运行在 `ubuntu-latest`，每 15 分钟直连官方更新源检测版本变化，下载安装包复核 SHA-256 摘要后自动更新 Cask 定义。用户安装时直接从官方地址下载。
- **重打包镜像流水线**（[`.github/workflows/autobump-iqiyi.yml`](.github/workflows/autobump-iqiyi.yml)）
  运行在 `macos-latest`，针对 `iqiyi` 等无法在 macOS 上直接通过 Homebrew 安装的 DMG：直连官方拉取安装包 → 读取 App Bundle 的 `CFBundleShortVersionString` 作为权威版本 → 执行 `codesign --verify --deep --strict` 与 `spctl` 公证校验 → 使用 `ditto` 重打为无 `.DS_Store` 的 ZIP 并回验签名 → 发布至本仓 GitHub Releases 并仅保留最近 2 个历史版本。
- **故障隔离与可见性**
  两个工作流共用 `concurrency: refill-autobump` 防止并发推送冲突；单个 Cask 通过 [`scripts/run-bump.sh`](scripts/run-bump.sh) 隔离执行，互不阻塞，最终由 [`scripts/finish-bump.sh`](scripts/finish-bump.sh) 生成 Job Summary 并在出现异常时标红告警。
- **持续质检**（[`.github/workflows/ci.yml`](.github/workflows/ci.yml)）
  每次 Push 与 PR 均会自动执行 [`scripts/check-consistency.sh`](scripts/check-consistency.sh)，校验 Cask Ruby 语法、脚本 ShellCheck 规范以及 Casks / Bump 脚本 / Workflow 三方清单一致性。

## Mac App Store 专属应用

部分应用仅通过 Mac App Store 分发（无公开 DMG/ZIP 直链且带有 App Store DRM），在现代 Homebrew Cask 沙箱环境下无法调用 `mas` 完成安装。因此 Refill 不为这类软件提供 Cask，如需命令行一键安装可直接使用 [`mas`](https://github.com/mas-cli/mas)：

```bash
brew install mas
mas get <App Store ID>
```

| 软件 | 说明 | App Store ID | 安装命令 |
| :--- | :--- | :---: | :--- |
| AndroMeld | 在 Mac 上使用 Android 应用、互传文件与剪贴板（需 macOS 15+） | `6762439757` | `mas get 6762439757` |

## 参与贡献

欢迎提交 Issue 推荐新软件、反馈安装问题，或直接发起 Pull Request：

- **推荐新软件**：使用 [软件收录请求模板](.github/ISSUE_TEMPLATE/software_request.yml)
- **反馈故障**：使用 [故障与问题反馈模板](.github/ISSUE_TEMPLATE/bug_report.yml)
- **提交代码**：请参阅 [CONTRIBUTING.md](CONTRIBUTING.md) 了解目录结构、脚本公共库与本地验证流程

## 许可证与免责声明

本项目中的 Cask 定义、自动化脚本与文档基于 [MIT License](LICENSE) 开源分发。

本 Tap 所收录软件的所有权、版权与商标均归各自开发者或厂商所有。除明确标注为重打包镜像的应用外，所有安装包均由 Homebrew 直接从软件官方地址下载。
