# Workseed

[![CI](https://github.com/guanshan/workseed/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/guanshan/workseed/actions/workflows/ci.yml)
[![Release](https://github.com/guanshan/workseed/actions/workflows/release.yml/badge.svg)](https://github.com/guanshan/workseed/actions/workflows/release.yml)
[![Latest Release](https://img.shields.io/github/v/release/guanshan/workseed?display_name=tag)](https://github.com/guanshan/workseed/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platforms: macOS | Linux](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux-lightgrey.svg)

[English](README.md) | [简体中文](README.zh-CN.md)

Workseed 用于初始化 macOS、Ubuntu / Debian 和 Fedora / RHEL 开发环境。它安装缺失的开发工具，并安全补充 Shell 配置；已安装且运行正常的工具会被保留，不会升级。Workseed 不负责持续更新已安装的软件。

## 运行条件

bootstrap 入口需要 POSIX `sh`、HTTPS CA 证书、DNS 与网络连接，以及 curl 或 wget。主引擎需要 Bash 4.4 或更高版本。macOS 最低版本为 14，并需要 Xcode Command Line Tools；Linux 支持 Ubuntu 22.04、Debian 12、当前及前一个仍受支持的 Fedora 版本，以及 RHEL 兼容版本 9。

## 安装

```sh
WORKSEED_VERSION=v0.1.0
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

`doctor` 只读检查开发机。`plan` 预览最终动作。`apply` 重新生成并冻结计划，确认后执行。`restore` 恢复配置文件，但不卸载软件。`list-tools`、`version` 和 `help` 提供参考信息。doctor 与 plan 支持 `--json`。

## Profile 与工具

默认 Profile 为 `base,shell,node,python,containers`。默认工具包括 Git 与构建工具；ripgrep、fd、fzf、bat、eza、zoxide、jq、Mike Farah yq、tmux 和 tlrc；由 fnm 管理的 Node.js、npm 与 pnpm；由 uv 管理的 Python；以及 Docker。`ops` 和 `extras` 需要显式启用。macOS 会跳过 `ops` 中的 iotop 与 sysstat。

## Docker 行为

运行正常的 Docker 会被保留。daemon 未启动或 socket 权限不足时只显示处理说明，不重新安装。macOS 使用 Docker Desktop；Linux 使用受支持的 Docker Engine 软件包。Workseed 不会自动把账户加入 `docker` 组。

## 配置与恢复

将 `config.example.conf` 复制到 `${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf`。解析器只接受文档列出的 `KEY=VALUE`，不会执行配置文件。修改前的文件保存在 `${XDG_STATE_HOME:-$HOME/.local/state}/workseed/runs/`。文件在 apply 后被人工修改时，restore 会拒绝覆盖。

上游提供 SHA-256 时，下载的 Release 资产会经过校验。同一发布流程提供的 digest 可以发现下载损坏与非预期资产替换，但上游账户或发布流程同时被攻破时，它不能证明来源真实性。

## 开发

安装 bats-core 1.12.0、ShellCheck 和 shfmt 后，运行 `make check`。更多信息见[架构说明](docs/ARCHITECTURE.md)与[贡献指南](CONTRIBUTING.md)。

## 许可证

项目使用 MIT 许可证，完整文本见 [LICENSE](LICENSE)。
