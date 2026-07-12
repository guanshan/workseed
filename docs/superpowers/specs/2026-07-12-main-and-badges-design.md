# Main 分支与 README 徽章设计

## 目标

将首次实现发布到标准 `main` 分支，在双语 README 顶部展示可验证的项目状态，并修复首次 GitHub Actions 运行发现的跨平台问题。

## 分支与发布

- 本地当前分支重命名为 `main`，推送后将 GitHub 默认分支切换为 `main`。
- 保留远端 `feat/workseed-initial-implementation`，直到 `main` CI 全绿；本次不删除远端分支。
- release workflow 继续要求 tag、`VERSION`、README、CHANGELOG 与 `main` 祖先关系一致。

## README 状态标识

英文与简体中文 README 使用相同顺序展示以下徽章：

1. `CI`：显示 `main` 分支 CI workflow 状态并链接到 workflow。
2. `Release`：显示 release workflow 状态并链接到 workflow。
3. `Latest Release`：显示 GitHub 最新 Release 并链接到 Releases 页面。
4. `License: MIT`：显示许可证并链接到仓库中的 `LICENSE`。
5. `Platforms: macOS | Linux`：静态说明支持的平台范围。

不添加无法独立验证的 ShellCheck、测试覆盖率或质量等级徽章。README 中所有仓库地址统一为 `guanshan/workseed`。

## CI 可移植性

- 消除新版 ShellCheck 对可选参数函数产生的 `SC2119` 与 `SC2120`。
- 测试摘要计算统一调用项目已有的跨平台 checksum helper，不直接依赖 GNU `sha256sum`。
- 需要模拟命令缺失的测试显式设置 `WORKSEED_FORCE_MISSING`，不依赖 runner 预装软件状态。
- checkout action 升级到使用受支持 Node.js runtime 的版本。
- Homebrew 安装步骤隔离 runner 已有第三方 tap 的 trust warning；不信任或执行第三方 tap 内容。

## 验证

- 本地 `make check`、网络资产摘要对账和 `git diff --check` 必须通过。
- `main` 推送后的完整 GitHub Actions 矩阵必须结束且无失败、取消或 warning。
