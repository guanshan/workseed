# macOS Apply CI 设计

## 目标

在 GitHub 托管的真实 macOS runner 上执行 Workseed 的 Node Profile 安装路径，覆盖 fnm 安装目录、Node.js、npm、pnpm 与重复执行幂等性。

## 范围

- 新增独立 `macos-apply` job，矩阵包含 `macos-14` Apple Silicon 与 `macos-15-intel`。
- 使用 `${{ runner.temp }}` 下的临时 `HOME`、`XDG_CONFIG_HOME`、`XDG_STATE_HOME`、`XDG_CACHE_HOME`、`XDG_DATA_HOME` 和 `XDG_RUNTIME_DIR`。
- 执行 `./workseed apply --profile node --yes` 两次。
- 第一次执行后加载 `${XDG_DATA_HOME}/fnm/fnm env --shell bash`，验证 fnm、Node.js、npm 与 pnpm 版本命令。
- 第二次执行必须成功，用于验证幂等性。

## 非目标

- 不安装 Docker Desktop。
- 不运行默认 Profile 或修改 runner 的真实用户配置。
- 不将 macOS apply 扩大为 release 阻塞之外的部署流程。

## 验证

- 仓库测试断言 job、矩阵、临时目录、两次 apply 和四个运行时验证命令存在。
- `make check` 必须通过。
- 推送后的两个 `macos-apply` 矩阵 job 必须在 GitHub Actions 上成功。
