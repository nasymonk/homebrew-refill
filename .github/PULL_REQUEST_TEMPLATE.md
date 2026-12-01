### 变更类型

- [ ] 📦 新增软件收录（新 Cask）
- [ ] 🔧 修复 / 更新已有软件
- [ ] ⚡ 优化 CI 或自动更新脚本
- [ ] 📝 文档或规范更新

---

### 变更摘要

<!-- 简要描述本次 PR 的目的与涉及的 Cask / 脚本 -->

- **软件 / Cask 名称**：
- **官方网站**：
- **上游版本源**：
- **当前版本**：

---

### 本地验证清单

提交 PR 前请在本地完成以下检查并勾选：

- [ ] 已运行 `bash scripts/check-consistency.sh`（语法、ShellCheck 与清单一致性全部通过）
- [ ] 已在本地运行 `brew install --cask ./Casks/<name>.rb` 验证安装并可正常启动
- [ ] 已测试 `brew uninstall --cask --zap <name>` 验证卸载与残留清理路径完整
- [ ] 如涉及自动更新脚本，已在本地执行 `bash scripts/bump-<name>.sh` 验证通过
- [ ] 已同步更新 `.github/workflows/autobump*.yml` 与 `README.md`
