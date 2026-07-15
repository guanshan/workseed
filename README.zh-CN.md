# Workseed

[![CI](https://github.com/guanshan/workseed/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/guanshan/workseed/actions/workflows/ci.yml)
[![Release](https://github.com/guanshan/workseed/actions/workflows/release.yml/badge.svg)](https://github.com/guanshan/workseed/actions/workflows/release.yml)
[![Latest Release](https://img.shields.io/github/v/release/guanshan/workseed?display_name=tag)](https://github.com/guanshan/workseed/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platforms: macOS | Linux](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux-lightgrey.svg)

[English](README.md) | [简体中文](README.zh-CN.md)

Workseed 用于初始化 macOS、Ubuntu / Debian、Fedora / RHEL 和 TencentOS Server 开发环境。它安装缺失的开发工具，并安全补充 Shell 配置；已安装且运行正常的工具会被保留，不会升级。Workseed 不负责持续更新已安装的软件。

## 运行条件

bootstrap 入口需要 POSIX `sh`、HTTPS CA 证书、DNS 与网络连接，以及 curl 或 wget。主引擎需要 Bash 4.4 或更高版本。macOS 最低版本为 14，并需要 Xcode Command Line Tools；Linux 支持 Ubuntu 22.04、Debian 12、当前及前一个仍受支持的 Fedora 版本、RHEL 兼容版本 9，以及 TencentOS Server 4。

## 安装

```sh
WORKSEED_VERSION=v0.1.6
curl -fL -o bootstrap.sh "https://github.com/guanshan/workseed/releases/download/${WORKSEED_VERSION}/bootstrap.sh"
sh bootstrap.sh --version "${WORKSEED_VERSION}"
```

已安装 Git 时，也可以克隆仓库：

```sh
git clone https://github.com/guanshan/workseed.git
cd workseed
./workseed doctor
./workseed plan
./workseed apply
```

## 命令

`doctor` 只读检查开发机。`plan` 预览最终动作。`apply` 重新生成并冻结计划，确认后执行。`restore` 恢复配置文件，但不卸载软件。`list-tools`、`version` 和 `help` 提供参考信息。doctor 与 plan 支持 `--json`；plan、apply 与 list-tools 接受 `--preset` 或 `--profile`。

## Preset

Preset 是具名的 Profile 组合。默认值为 `standard`，现有 `workseed apply` 行为保持不变。

| Preset | Profile | 用途 |
| --- | --- | --- |
| `basic` | `base,shell` | 系统基础能力与终端工具 |
| `standard` | `base,shell,node,python,containers` | 默认开发环境 |
| `full` | `base,shell,node,python,containers,interactive,extras` | 默认环境、Starship，以及可选运行时与编辑器 |

```sh
./workseed plan --preset full
./workseed apply --preset full
```

`full` 不包含 `ops` 或 `personal`，这两个 Profile 需要显式选择。`--preset` 与 `--profile` 不能同时使用。

## Profile 与安装软件

Workseed 只安装缺失的软件。`standard` 启用 `base,shell,node,python,containers`；其余 Profile 需要显式选择，或通过 `full` 启用。由于 Homebrew、APT 与 DNF 的软件包名称不同，下表使用 manifest 中的逻辑名称。

| Profile | 启用方式 | 软件与工具 |
| --- | --- | --- |
| `base` | 默认 | `git`、`curl`、`wget`、`ca-certificates`、`openssl`、`gnupg`、`lsof`、`rsync`、`vim`、`build-toolchain`、`unzip`、`zip`、`tar` |
| `shell` | 默认 | `ripgrep`、`fd`、`fzf`、`bat`、`eza`、`git-delta`、`zoxide`、`direnv`、`ncdu`、`duf`、`dust`、`shellcheck`、`shfmt`、`jq`、`yq`、`sqlite3`、`pv`、`btop`、`procs`、`hyperfine`、`tmux`、`tlrc` |
| `node` | 默认 | `fnm`、`node`、`npm`、`pnpm`、`corepack` |
| `python` | 默认 | `uv`、`python` |
| `containers` | 默认 | `docker-repo-tools`、`docker`、`buildx`、`compose` |
| `interactive` | `full` | `fontconfig`、`nerd-font`、`starship` |
| `ops` | 可选 | `nmap`、`tcpdump`、`mtr`、`socat`、`iperf3`、`iotop`、`sysstat` |
| `extras` | 可选 | `rust`、`bun`、`gh`、`neovim` |
| `personal` | 可选 | 默认不包含工具；可通过配置文件中的 `EXTRA_TOOLS` 添加。 |

`build-toolchain` 在 macOS 上表示 Xcode Command Line Tools，在 Linux 上表示对应的编译器与构建软件包。Node.js 通过 fnm 安装；npm 与 corepack 由 Node.js 提供，缺少 pnpm 时单独安装。macOS 上的 Docker Desktop 包含 Docker、buildx 与 Compose；`docker-repo-tools` 仅用于受支持的 Linux 发行版。macOS 会跳过 `ops` 中的 `iotop` 与 `sysstat`。

`interactive` 会保留已检测到的 Nerd Font；未检测到时安装 FiraCode Nerd Font，然后通过 Workseed 管理的 Shell 文件为 Bash 与 Zsh 启用 Starship。Workseed 不覆盖 `starship.toml`，也不修改终端应用当前选择的字体。

## Docker 行为

运行正常的 Docker 会被保留。daemon 未启动或 socket 权限不足时只显示处理说明，不重新安装。macOS 使用 Docker Desktop；Linux 使用受支持的 Docker Engine 软件包。Workseed 不会自动把账户加入 `docker` 组。

## 配置与恢复

将 `config.example.conf` 复制到 `${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf`。使用 `PRESET` 选择具名组合，或改用 `PROFILES` 指定 Profile；两个键不能同时出现。解析器只接受文档列出的 `KEY=VALUE`，不会执行配置文件。修改前的文件保存在 `${XDG_STATE_HOME:-$HOME/.local/state}/workseed/runs/`。文件在 apply 后被人工修改时，restore 会拒绝覆盖。

直接下载的 Release 资产都会按 manifest 中固定的 SHA-256 校验。上游提供 digest 时记录该值；上游未提供时，在代码审查期间计算并固定 Release 资产的校验值。这些校验可以发现下载损坏与非预期资产替换，但上游账户或发布流程同时被攻破时，不能证明来源真实性。

## 开发

安装 bats-core 1.12.0、ShellCheck 和 shfmt 后，运行 `make check`。更多信息见[架构说明](docs/ARCHITECTURE.md)与[贡献指南](CONTRIBUTING.md)。

## 许可证

项目使用 MIT 许可证，完整文本见 [LICENSE](LICENSE)。
