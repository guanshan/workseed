# 验收证据

本页将 `docs/specs/workseed-design.md` 第 15 节的验收标准映射到自动化检查。`make check`、官方二进制资产检查和本地容器 smoke 在实现工作区执行；macOS 与 arm64 实机任务由 GitHub CI 持续执行。

| # | 验收项 | 证据 |
| --- | --- | --- |
| 1 | 最低平台生成默认计划 | 本地容器已通过 Ubuntu 22.04/24.04、Debian 12/13、Fedora 43/44、Rocky Linux 9；`.github/workflows/ci.yml` 覆盖 macOS 14、当前 macOS 与 Intel macOS |
| 2 | 默认工具、运行时与 Docker 可验证 | `tests/unit/plan_accuracy.bats`、`tests/unit/runtimes.bats`、`tests/unit/docker_apply.bats`；CI arm64 job 实际安装全部二进制兜底资产 |
| 3 | 第二次执行幂等 | `tests/unit/core.bats`、`tests/unit/config_plan.bats`、`tests/unit/runtimes.bats` |
| 4 | 配置修改前备份 | `tests/unit/safety.bats`、`tests/unit/git_config.bats`、`tests/unit/state.bats` |
| 5 | restore 恢复配置但不卸载软件 | `tests/unit/safety.bats`；`cmd/restore.sh` 只处理运行记录中的文件 |
| 6 | 默认不安装 ops | `tests/unit/core.bats` |
| 7 | macOS 跳过 Linux 专属 ops 工具 | `tests/unit/core.bats` 与 `manifests/tools.tsv` |
| 8 | 禁止高风险安装命令 | `tests/integration/security.bats` |
| 9 | 运行记录不包含敏感环境 | `tests/integration/security.bats`、`tests/unit/state.bats` |
| 10 | POSIX 启动与 Bash 4.4+ 引擎 | `tests/integration/bootstrap.bats`、`scripts/dev/check-size.sh`、macOS CI job |
| 11 | Docker daemon/权限问题不触发重装 | `tests/unit/adapters.bats`、`tests/unit/plan_accuracy.bats` |
| 12 | bootstrap 不依赖 Git/Make | `tests/integration/bootstrap.bats` |
| 13 | 英中 README 对应且安装不依赖 Make | `tests/integration/repository.bats` |
| 14 | MIT License | `LICENSE`、`tests/integration/repository.bats` |
| 15 | Corepack 只读诊断 | `tests/unit/runtimes.bats`、`steps/doctor_checks.sh` |
| 16 | 固定 tag、归档和 checksum Release | `.github/workflows/release.yml`、`tests/integration/repository.bats` |
| 17 | delta prompt 非交互跳过 | `tests/unit/git_config.bats` |
| 18 | bats、系统矩阵与 Release 资产映射进入 CI | `.github/workflows/ci.yml`、`scripts/dev/check-binary-assets.sh`、arm64 CI job |
| 19 | 开源协作文件完整 | `tests/integration/repository.bats` |
| 20 | XDG 目录分离 | `lib/state.sh`、`lib/lock.sh`、`adapters/binary_release.sh`、`steps/shell_config.sh`、`bootstrap.sh` |
| 21 | 退出码 0/1/2/3 稳定 | `tests/unit/exit_codes.bats`、`tests/unit/prerequisites.bats`、`tests/unit/executor.bats` |
| 22 | JSON 命令面稳定 | `tests/unit/core.bats`、`tests/unit/doctor.bats`；仅 `doctor` 与 `plan` 接受 `--json` |
| 23 | build-toolchain 映射仅在 manifest | `tests/integration/security.bats`、`manifests/tools.tsv` |
| 24 | 分层、副作用、命名和尺寸门禁 | `scripts/dev/check-layers.sh`、`scripts/dev/check-size.sh`、`make check` |

## 已执行结果

- `make check`：ShellCheck、shfmt、分层、尺寸和 164 项 Bats 测试通过。
- `make test-native`：完整 bats 测试集使用原生平台检测执行；macOS runner 不再强制进入 Linux 模式。
- `scripts/dev/check-binary-assets.sh`：固定的可执行文件与字体 Release 资产通过 SHA-256 校验。
- YAML 解析：两个 workflow 与两个 Issue 表单通过。
- 容器只读 smoke：Ubuntu 22.04/24.04、Debian 12/13、Fedora 43/44、Rocky Linux 9 通过。
- 容器受控安装：Debian 12 的 `base` Profile 通过；Fedora 44 因当前镜像站元数据校验与 HTTP 403 中断，未形成 Workseed 映射失败证据。
