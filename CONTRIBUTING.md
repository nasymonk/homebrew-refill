# 贡献指南

感谢你关注并为 **Homebrew Refill** 贡献力量！本文档说明仓库结构、收录原则、新增 Cask 的开发规范以及本地验证方法。

## 收录原则

在新增 Cask 前，请确认目标软件同时满足以下条件：

1. 已通过 `brew search <name>` 确认官方 `homebrew-cask` **未收录**（或官方仅收录国际版/新版，而目标为独立维护的国内版或旧版本线）；
2. 软件作者未提供官方自建的 Homebrew Tap；
3. 来源公开合法，为标准 macOS 安装包（`.dmg` / `.zip` / `.pkg`），且存在可稳定检测更新的上游版本源。

## 仓库结构

```text
homebrew-refill/
├── Casks/                     # Homebrew Cask 定义文件（每个软件一个 .rb）
├── scripts/
│   ├── lib.sh                 # 公共函数库（字段读写、SHA-256、版本比较等）
│   ├── bump-<cask>.sh         # 各 Cask 对应的上游检测与更新脚本
│   ├── run-bump.sh            # 单个 Cask 故障隔离包装器
│   ├── finish-bump.sh         # 巡检结果汇总与状态判定
│   └── check-consistency.sh   # 语法、ShellCheck 与清单一致性检查
├── .github/
│   ├── workflows/
│   │   ├── ci.yml             # Push / PR 质检工作流
│   │   ├── autobump.yml       # 直链型 Cask 定时巡检（ubuntu-latest）
│   │   └── autobump-iqiyi.yml # 重打包型 Cask 定时巡检（macos-latest）
│   ├── ISSUE_TEMPLATE/        # Issue 模板
│   └── PULL_REQUEST_TEMPLATE.md
├── README.md
├── CONTRIBUTING.md
└── LICENSE
```

## 新增 Cask 步骤

### 1. 编写 Cask 定义

在 `Casks/<name>.rb` 创建标准 Homebrew Cask 定义，遵循官方 stanza 顺序：

`version` → `sha256` / `on_arm` & `on_intel` → `url` → `name` → `desc` → `homepage` → `livecheck` → `auto_updates` → `depends_on` → `app` → `uninstall` → `zap`

- 尽量补充准确的 `uninstall quit:`（Bundle ID 可通过 `/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "/Applications/<App>.app/Contents/Info.plist"` 查看）；
- 实测应用运行后生成的偏好设置、缓存与状态目录，完善 `zap trash:`，但按 Homebrew 惯例不要清理用户的个人工作目录。

### 2. 编写自动更新脚本

在 `scripts/bump-<name>.sh` 编写上游巡检脚本并赋予可执行权限（`chmod +x`），建议复用 `scripts/lib.sh` 提供的公共函数：

- `cask_get_field "$CASK" version`：读取顶层字段；
- `cask_set_field "$CASK" version "$new_ver"`：安全改写顶层字段（带断言校验）；
- `cask_set_arch_sha256 "$CASK" "$arm_sha" "$intel_sha"`：改写双架构 `sha256`；
- `sha256_file <file>`：跨平台计算 SHA-256（兼容 Ubuntu `sha256sum` 与 macOS `shasum`）；
- `extract_app_name <zip>`：提取 ZIP 顶层 `.app` 名称；
- `version_compare <v1> <v2>`：按点分数值安全比较版本号。

常见上游策略参考：

- **Sparkle Appcast**：参考 [`scripts/bump-buhocleaner.sh`](scripts/bump-buhocleaner.sh)，使用 `xml.etree.ElementTree` 同时兼容属性式与子元素式版本号；
- **electron-builder YAML / JSON 更新接口**：参考 [`scripts/bump-qoder-cn.sh`](scripts/bump-qoder-cn.sh) 与 [`scripts/bump-qoder-ide.sh`](scripts/bump-qoder-ide.sh)；
- **新版 macOS 无法直接挂载的固定 URL DMG**：参考 [`scripts/bump-iqiyi.sh`](scripts/bump-iqiyi.sh)（需在 macOS runner 中校验签名并重打为 ZIP）。

### 3. 注册自动化工作流与文档

1. 在 `.github/workflows/autobump.yml`（或对应的 macOS workflow）添加 `Bump <name>` 步骤，并同步更新 `EXPECTED_CASKS`；
2. 同步更新 `scripts/finish-bump.sh` 的默认 `EXPECTED_CASKS`；
3. 在 `README.md` 的「已收录软件」表格中添加对应条目。

### 4. 本地验证

提交 PR 前请完成以下全部检查：

```bash
# 1. 运行仓库一致性、Ruby 语法与 ShellCheck 检查
bash scripts/check-consistency.sh

# 2. 验证自动更新脚本可正常运行
bash scripts/bump-<name>.sh Casks/<name>.rb

# 3. 本地安装、启动与深度卸载测试
brew install --cask ./Casks/<name>.rb
brew uninstall --cask --zap <name>
```

## 提交规范

- 代码注释与文档统一使用中文；
- Commit Message 采用英文类型前缀 + 中文描述，例如：
  - `feat: 新增 <name> cask 及自动更新脚本`
  - `fix: 修复 <name> appcast 版本解析异常`
  - `chore: 移除 <name> cask，改用官方源`
