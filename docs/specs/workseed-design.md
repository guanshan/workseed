# Workseed 开发机初始化器设计

> 状态：三轮评审通过（2026-07-11），可进入实现  
> 日期：2026-07-11  
> 目标仓库：`guanshan/workseed`
> Git 地址：`git@github.com:guanshan/workseed.git`

## 1. 项目定义

Workseed 用于初始化一台新的 macOS 或 Linux 开发机。它负责安装基础命令行工具、语言运行时、Docker 和可选的运维工具，并以可恢复、可重复执行的方式补充 Bash、Zsh、Git 和 Vim 配置。

Workseed 是独立项目，不是 Upkeep 的子命令。两者的职责不同：

- Workseed 负责把新机器从「可登录」配置到「可开发」。
- Upkeep 负责更新已经存在的本地包管理器和工具链。

### 1.1 项目名称

项目名称采用 `workseed`，含义是为一台工作站播种开发环境。名称能表达「首次初始化」，同时不与某一种语言、包管理器或 dotfiles 管理方式绑定。

GitHub Description：

> Bootstrap a consistent development environment on macOS, Ubuntu/Debian, and Fedora/RHEL.

中文简介：

> 为 macOS 和主流 Linux 开发机安装常用工具、语言运行时与 Shell 配置。

建议的 GitHub Topics：

```text
bootstrap dotfiles developer-tools workstation macos linux shell zsh bash docker
```

## 2. 目标与非目标

### 2.1 目标

1. 支持 macOS、Ubuntu / Debian、Fedora / RHEL 系发行版。
2. 在只具备系统 Shell 和网络连接的新机器上启动。
3. 提供只读检测和执行预览，明确展示将安装的软件与将修改的文件。
4. 默认安装适合日常开发的命令行工具，并允许通过 Profile 增减工具。
5. 使用 fnm 管理 Node.js，使用 uv 管理 Python，避免修改系统 Python。
6. 安全补充 `.zshrc`、`.bashrc` 和相关启动文件，不覆盖已有内容。
7. 支持导入已有 `.vimrc`，并为所有配置修改保留备份。
8. 重复执行时保持幂等；单项失败后继续处理其他独立项，最后统一汇总。
9. 不把 token、SSH 私钥、npm 凭据或其他敏感信息写进仓库和运行记录。
10. 每个工具都先检测现状；已经安装且可以正常使用时，不重新安装或升级。
11. 使用 MIT 许可证，并提供内容一致的英文与简体中文 README。

### 2.2 非目标

- 不负责持续更新所有工具；持续更新由 Upkeep 或各包管理器负责。
- 不修改具体业务项目的依赖、lockfile、虚拟环境或编辑器工程配置。
- 不自动登录 GitHub、npm、云平台或公司内部系统。
- 不自动生成、上传或替换 SSH 密钥。
- 不把整台机器配置成服务器，也不管理防火墙、SELinux 和内核参数。Docker Profile 可以管理 Docker 自身的 systemd 服务。
- 不以容器、Nix、Ansible 或完整配置管理系统替代宿主机初始化。
- 首个版本不支持 Windows、WSL、Arch Linux、Alpine Linux 和 Fish。

## 3. 设计原则

### 3.1 预览先于修改

`plan` 必须输出最终解析后的动作，包括安装来源、包名、目标版本、需要 sudo 的步骤和文件修改。`apply` 默认再次显示摘要并请求确认；CI 或自动化环境可显式传入 `--yes`。

### 3.2 用户配置优先

已有工具和配置不能被静默替换。发现现有 Node.js、Python、Shell 初始化代码或 Git pager 时，计划中标记「保留」「补充」或「将改变 PATH 优先级」。

工具探测不能只依赖 `command -v`。适配器需要结合版本命令、包管理器记录、应用目录和最小健康检查判断状态。已经安装且实现正确的工具一律标记为 `KEEP`，即使系统仓库存在更新版本也不升级。命令存在但无法运行、实现不符或安装不完整时，标记为 `WARN` 或 `blocked`，不得直接覆盖。

### 3.3 系统包优先，官方二进制其次

安装来源按以下顺序选择：

1. 系统原生包管理器；
2. 工具官方发布的预编译二进制及校验文件；
3. 工具官方安装器；
4. 跳过并给出人工安装说明。

默认不使用 Cargo、Go 或 npm 从源码编译通用系统工具。直接下载时必须使用 HTTPS；上游提供 SHA-256 校验值时必须校验。

SHA-256 的信任边界必须准确说明：与二进制同源发布的 checksum 可以发现下载损坏、资产错配和非预期替换，但不能防止上游发布账号或同一发布流程同时被攻破。Workseed 不把 checksum 描述成来源真实性证明；更强的签名、证明材料和集中 lock manifest 留待后续版本。

### 3.4 不替换传统命令

安装 `bat`、`eza`、`dust`、`procs` 后，不默认覆盖 `cat`、`ls`、`du`、`ps`。新工具保留自己的命令名，只增加少量无歧义的快捷命令。这样可以保持脚本兼容性，也避免开发者在 SSH 到其他机器后产生错误预期。

### 3.5 最小特权

sudo 仅用于系统包管理器和确实需要系统权限的步骤。不得执行 `curl ... | sudo sh`，不得用 sudo 安装 npm、pnpm、Python 包或用户级二进制。使用 sudo 前必须显示将执行的命令组。

## 4. 支持范围

### 4.1 平台矩阵

| 平台 | 最低版本 | 包管理器 | CPU 架构 | 支持级别 |
| --- | --- | --- | --- | --- |
| macOS | 14 Sonoma | Homebrew | Apple Silicon、Intel | P0 |
| Ubuntu | 22.04 LTS | APT | x86_64、arm64 | P0 |
| Debian | 12 | APT | x86_64、arm64 | P0 |
| Fedora | 当前版本及前一个仍受支持版本 | DNF | x86_64、arm64 | P0 |
| RHEL 及兼容发行版 | 9 | DNF | x86_64、arm64 | P1；受仓库可用性限制 |
| TencentOS Server | 4 | DNF | x86_64、arm64 | P1；使用发行版软件源 |

平台识别不能只读取 `uname`。Linux 必须读取 `/etc/os-release`，使用 `ID` 和 `ID_LIKE` 选择适配器。无法确定发行版时，`doctor` 可以运行，`apply` 必须拒绝修改系统。

### 4.2 Shell 范围

- macOS 默认支持 Zsh，并兼容开发者主动使用的 Bash。
- Linux 同时支持 Bash 和 Zsh；缺少 Zsh 时由 Profile 决定是否安装。
- 不自动执行 `chsh`。需要切换默认 Shell 时输出明确的人工命令和影响说明。
- `bootstrap.sh` 和根目录 launcher 使用 POSIX `sh`，并兼容 macOS 自带 Bash 3.2。
- 主引擎要求 Bash 4.4 或更高版本，可以使用关联数组和 `mapfile`。macOS 由 bootstrap 在明确确认后通过 Homebrew 安装现代 Bash，再由 launcher 显式调用该解释器。
- 不使用 Zsh 实现主引擎，避免维护 Bash / Zsh 两套执行语义；Zsh 只属于用户 Shell 配置范围。

这一两阶段约束是明确的工程决策：旧 Shell 只承担探测、下载和解释器引导，计划、状态机、manifest 与安装器不承担 Bash 3.2 兼容成本。

### 4.3 最低运行条件

Workseed 面向接近空白的新机器，不能要求预先安装 Git 或 Make。启动阶段的最低条件如下：

| 条件 | 是否必须提前具备 | 说明 |
| --- | --- | --- |
| 支持的操作系统 | 是 | macOS、Ubuntu / Debian、Fedora / RHEL 系发行版 |
| `/bin/sh` | 是 | 执行最小化的 POSIX `bootstrap.sh` |
| `curl` 或 `wget` | 二选一 | 通过 HTTPS 下载 Workseed；两者都缺失时给出系统包管理器命令 |
| HTTPS CA 证书 | 是 | 验证 GitHub 和工具上游的 TLS 证书 |
| DNS 与外网访问 | 是 | 访问 GitHub、系统仓库和工具官方发布地址 |
| APT、DNF 或 Homebrew | 是或可安装 | 安装系统级软件包 |
| sudo 或管理员权限 | 按步骤需要 | 仅用于系统包和明确列出的系统配置 |
| Bash | 主引擎需要 4.4+ | Linux 检查版本并按需安装；macOS 先使用系统 Bash 3.2 完成 Homebrew 前置引导，再安装现代 Bash |
| Git | 否 | 由 Workseed 首批安装；已有 Git 时可以使用 clone 入口 |
| Make | 否 | 仅作为开发和测试的便捷入口，不参与正式运行流程 |
| SSH Key | 否 | 初始化下载使用 HTTPS，不依赖 GitHub SSH 认证 |

macOS 安装 Homebrew 前需要系统自带 Bash 和 Xcode Command Line Tools。bootstrap 检查 `xcode-select -p`；缺少 CLT 时提示执行 `xcode-select --install` 并退出，完成后重新运行。CLT 安装可能弹出系统界面，不能声明为完全无人值守。Homebrew 就绪后再安装现代 Bash，不能把「按需安装 Bash」描述成 macOS 首个动作。

### 4.4 启动入口

仓库根目录提供使用 POSIX `sh` 编写的小型 `bootstrap.sh`。它负责检测平台、选择 `curl` 或 `wget`、准备现代 Bash、下载指定 release 的完整 Workseed，并依次运行 `doctor` 和 `plan`。除现代 Bash 及其必需的 CLT / Homebrew 外，其他安装动作仍由 `workseed apply` 执行。bootstrap 必须先展示前置修改并取得确认，不静默安装。

bootstrap 不读取 `main` 分支归档，也不通过 GitHub API 拼接未经校验的源码。每个 GitHub Release 发布固定名称的 bootstrap、版本化归档和 SHA-256 文件。release 版 README 中的安装示例固定到当前 tag，不使用 raw `main` URL：

```bash
WORKSEED_VERSION=v0.1.0
curl -fL -o bootstrap.sh \
  "https://github.com/guanshan/workseed/releases/download/${WORKSEED_VERSION}/bootstrap.sh"
sh bootstrap.sh --version "${WORKSEED_VERSION}"
```

`v0.1.0` 是格式示例，发布准备提交必须把 README 中的示例更新为实际 tag，release workflow 只负责校验。bootstrap 下载 `workseed-${version}.tar.gz` 和对应 `.sha256`，先校验再解压到 `${XDG_DATA_HOME:-$HOME/.local/share}/workseed/versions/${version}`，最后原子更新 `$HOME/.local/bin/workseed` 链接。失败时删除临时目录，不改变当前有效版本。

已有 Git 时可以直接克隆，不要求 Make：

```bash
git clone https://github.com/guanshan/workseed.git
cd workseed
./workseed doctor
./workseed plan
./workseed apply
```

克隆入口在缺少引擎 Bash 时不静默降级：launcher 输出与 bootstrap 相同的准备指引并以退出码 3 结束（见 §13.1）。

`bootstrap.sh` 必须保持职责有限，不复制主程序的平台适配、工具清单和安装逻辑。版本、release 资产和校验规则见 §13.4。

## 5. 工具选型

### 5.1 Profile 模型

Workseed 使用组合式 Profile，并提供透明映射到 Profile 的 Preset。Preset 不引入独立安装逻辑。

| Profile | 默认启用 | 用途 |
| --- | --- | --- |
| `base` | 是 | 系统基础能力、Git、下载、编译和数据处理 |
| `shell` | 是 | 交互式 Shell 效率工具和终端工作流 |
| `node` | 是 | fnm、Node.js LTS、npm、pnpm；Corepack 仅兼容检测 |
| `python` | 是 | uv 和 uv 管理的 Python |
| `containers` | 是 | Docker Engine / Desktop、CLI、Buildx 和 Compose |
| `interactive` | 否 | FiraCode Nerd Font 与 Starship 提示符 |
| `ops` | 否 | 网络排障、抓包、吞吐测试和 Linux 性能分析 |
| `extras` | 否 | Rust、Bun、GitHub CLI、Neovim 等扩展能力 |
| `personal` | 否 | 仓库外的个人 dotfiles 与 Git 身份配置 |

默认组合为：

```text
base,shell,node,python,containers
```

Preset 映射固定为：

```text
basic=base,shell
standard=base,shell,node,python,containers
full=base,shell,node,python,containers,interactive,extras
```

不带 `--preset` 或 `--profile` 的 plan 与 apply 使用 `standard`。`full` 不包含 `ops` 或 `personal`。

### 5.2 默认工具

以下工具建议默认安装。它们体积可控、用途明确，并适合大多数开发机。

| 类别 | 工具 | 决策与用途 |
| --- | --- | --- |
| 基础 | `git`、`curl`、`wget`、`ca-certificates`、`openssl`、`gnupg` | 克隆仓库、下载内容、校验签名和建立可信 HTTPS 连接 |
| 系统 | `lsof`、`rsync`、`vim` | 定位文件占用、同步目录和处理远程终端中的文本文件 |
| 构建 | `build-toolchain`、`unzip`、`zip`、`tar` | 满足常见原生依赖和安装器前置条件 |
| 搜索 | `ripgrep`、`fd`、`fzf` | 代码搜索、文件发现和交互式筛选；命令分别为 `rg`、`fd`、`fzf` |
| 查看 | `bat`、`eza`、`git-delta` | 带语法高亮的文件查看、目录展示和 Git diff |
| 导航 | `zoxide`、`direnv` | 加速目录跳转，并按目录加载经过授权的开发环境变量 |
| 磁盘 | `ncdu`、`duf`、`dust` | 分别提供交互式目录分析、文件系统容量概览和快速目录体积分布 |
| Shell 开发 | `shellcheck`、`shfmt` | 静态检查和格式化 Shell 脚本 |
| 数据 | `jq`、`yq`、`sqlite3`、`pv` | 处理 JSON、YAML、SQLite 数据和管道进度 |
| 进程 | `btop`、`procs` | 交互式资源监控和现代化进程列表 |
| 测试 | `hyperfine` | 命令基准测试，适合比较脚本和构建命令 |
| 会话 | `tmux` | 长任务、远程连接和断线恢复 |
| 帮助 | `tlrc` | 官方 Rust `tldr` 客户端，用户命令仍为 `tldr` |

工具实现必须记录「逻辑名」「平台包名」和「实际命令名」，不能假设三者一致。例如 Debian / Ubuntu 可能使用 `fd-find` 包名并提供 `fdfind`，部分版本中的 `bat` 命令可能是 `batcat`。适配器需要创建用户级兼容链接，或让 Workseed 自己的配置引用实际命令；不得覆盖系统文件。

`build-toolchain` 是 manifest 中的逻辑工具，不是实际包名。平台映射固定为：macOS 检查并使用 Xcode Command Line Tools；APT 安装 `build-essential` 和 `pkg-config`；DNF 安装最小集合 `gcc`、`gcc-c++`、`make`、`pkgconf-pkg-config`。不使用 DNF 的完整 `Development Tools` group，避免安装与开发机初始化无关的工具。实现后，平台包名只能出现在 manifest 数据中。

默认清单中的 `eza`、`duf`、`dust`、`procs`、`git-delta` 和 `tlrc` 不能假定存在于所有最低支持版本的系统仓库。P0 的 `binary.sh` 必须覆盖全部默认工具的操作系统、CPU 架构、release 资产名、压缩格式、目标命令名和 checksum 规则。P2 的「更多工具映射」仅指 `ops`、`extras` 和后续新增工具，不能把默认 Profile 所需映射推迟到 P2。

### 5.3 运维增强工具

以下工具均值得提供，但不建议默认安装，统一进入 `ops` Profile。

| 工具 | 推荐结论 | 原因与边界 |
| --- | --- | --- |
| `nmap` | 推荐按需安装 | 网络扫描可能触发公司安全策略；运行前应确认目标网络授权 |
| `tcpdump` | 推荐按需检测 | macOS 和部分 Linux 已预装；抓包通常需要 root 或 capability |
| `mtr` | 推荐按需安装 | 适合持续路由诊断；ICMP / raw socket 能力可能受限 |
| `socat` | 推荐按需安装 | 适合端口转发、Unix Socket 和协议调试，能力较底层 |
| `iperf3` | 推荐按需安装 | 测试吞吐需要对端 `iperf3` 服务，不能单机完成完整验证 |
| `iotop` | 仅 Linux | 通常需要 root 或内核能力；macOS 不安装 |
| `sysstat` | 仅 Linux | 提供 `iostat`、`mpstat`、`pidstat`；是否启用采集服务不由 Workseed 决定 |

结论：清单中的工具都可以纳入项目，但 `nmap`、`tcpdump`、`mtr`、`socat`、`iperf3`、`iotop` 和 `sysstat` 不属于默认开发环境。这样既保留完整能力，也避免在普通开发机上引入不必要的权限和安全问题。

### 5.4 同名工具与版本决策

#### `yq`

统一采用 Mike Farah 的 Go 实现，即 `mikefarah/yq` v4。Linux 发行版中的同名包可能是不同实现或过期版本，适配器安装后必须验证：

```bash
yq --version
```

输出必须能识别为 Mike Farah v4。无法从系统仓库取得正确实现时，改用官方发布二进制，不使用未维护的 Debian 上游包。

#### `tldr`

统一选择 tldr-pages 官方 Rust 客户端 `tlrc`，对外命令为 `tldr`。不使用已经落后于更新的 Node.js 客户端，也不同时安装 `tealdeer`、`tlrc` 和 Python `tldr`，避免命令冲突。

#### `git-delta`

逻辑工具名采用 `git-delta`，命令名是 `delta`。安装后仅在开发者启用对应配置时设置 Git pager；发现已有 `core.pager` 或 `interactive.diffFilter` 时不覆盖。

#### `dust` 与 `procs`

两者作为增强命令存在，不设置 `du` 和 `ps` 别名。系统仓库缺失时允许使用官方预编译二进制；没有可信二进制或校验信息时标记为跳过。

## 6. 语言运行时

### 6.1 Node.js

Node.js Profile 的安装顺序如下：

1. 安装 fnm，但禁止 fnm 安装器直接修改 rc 文件。
2. 由 Workseed 写入统一的 fnm Shell 初始化片段。
3. 执行 `fnm install --lts`，解析并记录实际安装版本。
4. 将该 LTS 版本设为 fnm 默认版本。
5. 验证 Node.js 和随 Node.js 提供的 npm。
6. 按平台选择 pnpm 安装器：Linux 和 Apple Silicon macOS 使用官方 standalone，Intel macOS 使用 fnm 当前 Node.js 附带的 npm 执行 `npm install -g pnpm`。
7. standalone 安装时把安装器的 rc 写入目标指向临时文件，由 Workseed 自己配置 `PNPM_HOME`，不允许上游安装器直接修改 `.zshrc` 或 `.bashrc`。
8. 验证 pnpm，并记录实际版本和安装来源；不在任意业务目录中写入 `packageManager` 字段。
9. 检测已有 Corepack 与 shim，只报告兼容状态，不安装、更新、启用或禁用 Corepack。

推荐 Shell 初始化：

```bash
eval "$(fnm env --use-on-cd --shell zsh)"
```

Bash 使用显式的 `--shell bash`。显式 Shell 参数可避免运行时推断，也与 fnm 官方建议一致。

如果机器已有非 fnm 管理的 Node.js，`plan` 必须显示安装 fnm 后可能发生的 PATH 优先级变化。Workseed 不卸载系统 Node.js。

pnpm 维护者推荐 standalone，因为它不要求系统预先安装 Node.js；但 pnpm 11 的 standalone 不支持 Intel macOS，因此 `auto` 模式保留 npm 回退。pnpm 读取具体项目的 `packageManager` 字段并按当前版本的默认策略下载对应 pnpm 版本；Workseed 不修改业务项目。Corepack 从 Node.js 25 起不再随 Node.js 分发，不进入 P0 安装路径，只保留对已有环境和 shim 冲突的诊断。

### 6.2 Python

Python Profile 使用 uv 管理开发用 Python：

1. 安装 uv。
2. 执行 `uv python install` 安装当前稳定版本，并记录解析后的完整版本。
3. 验证版本化 Python 命令和 `uv python list`。
4. 不调用系统 pip，不绕过 PEP 668，不修改 `/usr/bin/python3`。
5. 不默认使用仍属于实验能力的 `uv python install --default`。

项目开发优先使用 `uv run`、`uv venv` 和项目内 `.python-version`。若确实需要全局 `python` / `python3` 指向 uv 管理版本，必须通过显式配置启用，并在 `plan` 中提示 PATH 变化。

### 6.3 Docker

`doctor` 无论是否启用 `containers` Profile，都检查 Docker 的安装和运行状态。检查项包括：

```bash
docker --version
docker compose version
docker info
```

三项检查用于区分以下状态：

| 状态 | 处理方式 |
| --- | --- |
| Docker CLI、Compose 和 daemon 均正常 | 标记 `KEEP`，不安装、不升级 |
| Docker CLI 已安装，但 daemon 未启动 | 标记 `WARN`，给出启动方式，不重新安装 |
| Docker CLI 已安装，但当前用户无 socket 权限 | 标记 `WARN`，说明权限处理方式，不重新安装 |
| 只有 Docker CLI，没有 Desktop、Engine 或其他 daemon | 保留 CLI，只安装缺失的容器后端和插件 |
| Docker Desktop 应用存在，但 CLI 不在 PATH | 标记 `WARN` 或只修复用户级 PATH，不重装应用 |
| Docker CLI 正常，但缺少 Compose 或 Buildx | 只计划安装缺失组件 |
| 未检测到 Docker | 启用 `containers` 时计划安装；未启用时仅报告 |

macOS 默认安装 Docker Desktop。优先通过 Homebrew Cask 安装；安装完成后，首次启动、许可确认和需要管理员授权的系统组件由开发者在界面中完成。Workseed 不静默接受许可协议。检测时同时检查 `/Applications/Docker.app`、Homebrew Cask 记录和 `docker` 命令，避免因为 Docker Desktop 尚未启动而重复安装。

Ubuntu / Debian 和 Fedora 优先使用 Docker 官方仓库，安装 Docker Engine、CLI、containerd、Buildx 和 Compose 插件。已有发行版自带的 `docker.io`、Moby 或其他兼容安装只要健康检查通过就保留，不迁移到 Docker CE。RHEL 及兼容发行版仅使用经过验证的平台包映射；没有可靠来源时标记为 `SKIP`，不复用未经支持的仓库配置。

Linux 安装完成后，启动 Docker systemd 服务属于计划中的独立动作。Workseed 不自动把当前用户加入 `docker` 组，因为该组可以取得接近 root 的主机权限；只输出风险说明和人工操作命令。`docker info` 因权限失败时不能误判为安装失败。

## 7. 命令行接口

入口命令为 `workseed`，仓库开发阶段允许使用 `./workseed`。

```text
workseed doctor [--json]
workseed plan [--preset <name> | --profile <names>] [--config <path>] [--json]
workseed apply [--preset <name> | --profile <names>] [--config <path>] [--yes]
workseed restore [--run <id>] [--yes]
workseed list-tools [--preset <name> | --profile <names>] [--platform <name>]
workseed version
workseed help
```

以上是 P0 命令面。仅 `doctor` 和 `plan` 接受 `--json`，其他子命令收到该参数时按未知参数处理并返回退出码 2。`workseed version` 输出与仓库根目录 `VERSION` 文件一致的版本号。

### 7.1 `doctor`

只读检查：

- 操作系统、发行版、CPU 架构和当前 Shell；
- 网络、DNS、TLS、磁盘空间和 sudo 可用性；
- 系统包管理器及锁状态；
- 已安装工具、版本和来源；
- rc 文件、PATH、XDG 目录和可能的命令冲突；
- fnm、Node.js、npm、Corepack、pnpm、uv 和 Python 状态；
- Docker Desktop / Engine、CLI、daemon、Buildx、Compose 和 socket 权限状态。

警告不等于失败。JSON 输出使用稳定字段，退出码语义与文本输出一致。

### 7.2 `plan`

输出按执行顺序排列的动作，每项至少包含：

```text
状态    工具或文件    动作    来源    是否需要 sudo    说明
```

状态包括 `install`、`configure`、`keep`、`skip`、`warn` 和 `blocked`。存在 `blocked` 时，`plan` 返回退出码 3，`apply` 不得开始。

`plan` 是基于当前环境生成的只读预览，不产生可供后续 `apply` 消费的授权文件。这样可以避免机器状态变化后执行过期计划。

### 7.3 `apply`

- `apply` 重新探测环境并生成一次新计划，然后展示并确认；确认后的计划在本次运行中冻结并保存到运行记录，不再静默解析。
- 默认交互确认，`--yes` 才允许无交互执行。
- 同一包管理器的系统包合并为一次安装，减少 sudo 次数。
- 单个独立工具失败后继续；依赖该工具的后续步骤标记为跳过。
- 结束时汇总完成、保留、跳过、警告和失败。
- 只要存在失败，退出状态必须为非零。
- `GIT_DELTA=prompt` 遇到 `--yes`、非 TTY 或 CI 时不发起询问，按 `skip` 处理并输出 `WARN`；自动化启用 delta 必须显式配置 `GIT_DELTA=enable`。

### 7.4 `restore`

`restore` 只恢复 Workseed 修改过的配置文件和 Git 配置，不自动卸载软件包。自动卸载无法可靠判断软件是否已被其他项目使用，因此不属于安全操作。

恢复前先显示目标运行记录和文件差异。文件在 Workseed 执行后又被人工修改时，默认拒绝覆盖，除非明确传入后续设计中定义的强制选项。

## 8. 配置模型

默认配置路径：

```text
${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf
```

配置文件采用受限的 `KEY=VALUE` 格式，由 Workseed 自行解析，不通过 `source` 执行。首个版本支持以下字段：

```ini
PRESET=standard
NODE_CHANNEL=lts
PNPM_INSTALL_METHOD=auto
PYTHON_REQUEST=stable
DOCKER_BACKEND=auto
DOCKER_START_SERVICE=yes
DOCKER_GROUP=never
DEFAULT_SHELL=keep
GIT_DELTA=prompt
VIMRC_MODE=skip
VIMRC_SOURCE=
EXTRA_TOOLS=
EXCLUDED_TOOLS=
```

约束：

- 未知键必须报错，避免拼写错误被静默忽略。
- 重复键必须报错。
- 路径支持 `$HOME` 前缀，但不执行命令替换、反引号或任意 Shell 表达式。
- `EXTRA_TOOLS` 只能引用清单中已定义的逻辑工具名，不能直接拼接系统包名。
- `PRESET` 只接受 `basic`、`standard`、`full`；需要自定义组合时改用 `PROFILES`，两个键不能同时出现。
- 配置文件不得包含密码、token、registry 凭据或私钥。
- `DOCKER_GROUP` 首个版本只接受 `never`；加入 Docker 用户组必须由开发者人工执行。
- `GIT_DELTA` 只接受 `prompt`、`enable`、`disable`。`prompt` 在非交互环境中的行为按 §7.3 处理。
- `PNPM_INSTALL_METHOD` 接受 `auto`、`standalone`、`npm`；Intel macOS 的 `auto` 解析为 `npm`。
- 其余键同样封闭取值：`NODE_CHANNEL` 仅 `lts`，`PYTHON_REQUEST` 仅 `stable`，`DEFAULT_SHELL` 仅 `keep`，`VIMRC_MODE` 仅 `copy` / `symlink` / `skip`，`DOCKER_START_SERVICE` 仅 `yes` / `no`，`DOCKER_BACKEND` 首个版本仅 `auto`。

## 9. Shell 与 dotfiles 管理

### 9.1 生成文件

Workseed 管理以下文件：

```text
~/.config/workseed/shell/common.sh
~/.config/workseed/shell/bash.sh
~/.config/workseed/shell/zsh.sh
~/.config/workseed/shell/interactive.sh
```

`.bashrc` 和 `.zshrc` 只加入一个带标记的加载块：

```bash
# >>> workseed >>>
if [ -f "$HOME/.config/workseed/shell/common.sh" ]; then
    . "$HOME/.config/workseed/shell/common.sh"
fi
# <<< workseed <<<
```

Shell 专属文件由 `common.sh` 根据当前 Shell 加载。再次运行时替换标记块，不重复追加。

### 9.2 建议的 Shell 能力

- 将 `~/.local/bin` 放入 PATH，但只添加一次。
- 条件加载 fnm、zoxide、fzf 和 direnv；命令不存在时保持静默。
- 生成 Bash 和 Zsh 补全，但不在每次启动 Shell 时重新生成。
- 设置历史记录大小、重复命令处理和跨会话追加策略。
- 提供 `ll`、`la`、`lt` 等明确快捷命令，但不覆盖 `ls`。
- 不默认修改提示符主题，不安装 Oh My Zsh，不引入 Shell 插件框架。
- 不设置网络代理、私有 registry、TLS 绕过或公司内部环境变量。

### 9.3 启动文件差异

macOS 的 Bash 登录 Shell 可能只读取 `.bash_profile`。如果该文件没有加载 `.bashrc`，Workseed 可以建议添加加载块，但必须在计划中单独列出，不能假定所有 Bash 启动文件行为一致。

### 9.4 `.vimrc`

支持三种模式：

| 模式 | 行为 | 适用情况 |
| --- | --- | --- |
| `copy` | 备份目标后复制来源文件 | 来源文件可能移动；默认推荐 |
| `symlink` | 备份目标后创建软链接 | dotfiles 位于长期稳定的 Git 仓库 |
| `skip` | 不处理 `.vimrc` | 默认值 |

来源文件不存在、不可读或与目标相同均视为配置错误。Workseed 不解析或重写 `.vimrc` 内容。

### 9.5 Git 配置

可选配置包括默认分支名、pull 策略、自动纠错、颜色和 delta pager。`user.name`、`user.email`、签名密钥和凭据助手属于个人信息，只能来自仓库外配置或交互输入，且不得进入运行日志。

## 10. 状态、备份与幂等

### 10.1 目录

```text
${XDG_CONFIG_HOME:-$HOME/.config}/workseed/       用户配置和生成的 Shell 文件
${XDG_STATE_HOME:-$HOME/.local/state}/workseed/   每次执行的记录与配置备份
${XDG_CACHE_HOME:-$HOME/.cache}/workseed/         可重新下载的安装包和元数据
${XDG_DATA_HOME:-$HOME/.local/share}/workseed/    版本化安装内容
${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/workseed-${UID}/  并发锁
```

每次执行创建运行 ID，并保存：

```text
runs/<run-id>/plan.tsv
runs/<run-id>/result.tsv
runs/<run-id>/backups/
runs/<run-id>/checksums.tsv
```

日志不得包含完整环境变量、认证文件内容、命令历史或 Git 凭据。

### 10.2 幂等规则

- 每项安装前都执行专用探测函数；已安装且满足要求的工具标记为 `keep`，不得进入安装函数。
- 已安装版本即使不是最新版本也保留；Workseed 是初始化器，不是更新器。
- 部分安装只补充缺失组件。例如 Docker CLI 已存在但缺少 Compose 时，不重装 Docker Engine。
- 系统包由包管理器判断，不自行比较发行版版本字符串。
- 官方二进制安装需保存工具版本、来源 URL 和校验值。
- 标记配置块按完整边界替换；出现多个同名块时停止并提示人工检查。
- 写文件采用同目录临时文件加原子替换，替换前保存原文件和校验值。
- 只对 Workseed 自己创建的用户级兼容链接进行更新或删除。

### 10.3 并发控制

同一用户只允许一个 `apply` 或 `restore` 进程。Linux 优先使用 `flock`，macOS 回退原子目录锁，并保存 PID 以识别陈旧锁。`doctor` 和 `plan` 可以并行运行，但读取到正在执行的变更时应显示警告。

## 11. 执行流程

```text
解析参数
  -> 检测平台与架构
  -> 读取并校验配置
  -> 解析 Profile 和工具清单
  -> 探测现有环境
  -> 生成不可变计划
  -> 展示计划并确认
  -> 获取执行锁
  -> 创建运行记录与备份
  -> 安装系统基础包
  -> 安装用户级工具
  -> 安装 Node.js 和 Python
  -> 安装并检查 Docker
  -> 生成 Shell 配置
  -> 导入可选 dotfiles / Git 配置
  -> 执行验收检查
  -> 写入结果并汇总
```

每次 `apply` 自己完成探测和计划生成，不读取之前独立执行的 `plan` 输出。确认后不得重新静默解析成不同计划；如果包索引刷新、配置文件变化或关键前置条件变化导致本次冻结计划失效，应停止并要求重新执行 `apply`。

## 12. 错误处理

### 12.1 错误分类

| 类型 | 示例 | 处理方式 |
| --- | --- | --- |
| 使用错误 | 未知参数、无效 Profile | 立即退出，状态码 2 |
| 平台阻断 | 不支持的发行版或架构 | `doctor` 报告，`plan` / `apply` 返回状态码 3 |
| 前置阻断 | 无网络、磁盘不足、sudo 不可用 | 计划标记 `blocked`，状态码 3 |
| 工具失败 | 单个包或二进制安装失败 | 记录失败，继续独立步骤，最终状态码 1 |
| 依赖失败 | fnm 失败后无法安装 Node.js | 后续依赖步骤标记跳过，最终状态码 1 |
| 配置冲突 | 多个标记块、目标文件在执行中变化 | 不覆盖文件，状态码 1 |
| 验证失败 | 命令存在但版本或实现不符 | 视为安装失败，状态码 1 |

### 12.2 退出码

| 退出码 | 名称 | 语义 |
| --- | --- | --- |
| 0 | 完成 | 命令完成且没有 `FAIL` 或 `blocked`；允许存在 `KEEP`、`SKIP` 和 `WARN` |
| 1 | 执行失败 | 已开始执行，但至少一个步骤安装、配置、验证或恢复失败 |
| 2 | 使用错误 | 参数、子命令、Profile 或配置格式无效，包括不支持 `--json` 的子命令收到该参数 |
| 3 | 拒绝执行 | 前置条件产生 `blocked`，命令在系统修改前停止 |

退出码属于 P0 稳定接口。文本和 JSON 输出必须使用同一套语义；不得根据是否为交互终端改变退出码。

### 12.3 输出约定

所有步骤使用统一状态：

```text
DONE  已完成
KEEP  已满足，无需修改
SKIP  根据平台或配置跳过
WARN  可继续，但需要注意
BLOCKED 前置条件不满足，拒绝执行
FAIL  处理失败
```

终端输出不得依赖颜色表达唯一信息。检测到非交互终端或 `NO_COLOR` 时关闭颜色。

## 13. 仓库结构

```text
workseed/
├── workseed                          # POSIX launcher；定位引擎 Bash 并 exec cmd/main.sh；目标小于 150 行
├── bootstrap.sh                      # POSIX sh；只做前置检查、release 下载与转交
├── lib/                              # 基础能力；禁止 sudo、网络和用户配置写入
│   ├── output.sh
│   ├── error.sh
│   ├── platform.sh
│   ├── probe.sh
│   ├── config.sh
│   ├── manifest.sh
│   ├── plan.sh
│   ├── state.sh
│   └── lock.sh
├── manifests/                        # 纯数据，不含流程逻辑
│   ├── tools.tsv
│   ├── binaries.tsv
│   ├── fonts.tsv
│   ├── presets.conf
│   └── profiles.conf
├── adapters/                         # 主引擎安装和系统通道；允许受控 sudo / 网络
│   ├── brew.sh
│   ├── apt.sh
│   ├── dnf.sh
│   ├── binary.sh
│   ├── font_release.sh
│   └── system.sh
├── steps/                            # 领域编排；调用 adapters 和 lib
│   ├── node.sh
│   ├── python.sh
│   ├── docker.sh
│   ├── fonts.sh
│   ├── shell_config.sh
│   ├── git_config.sh
│   └── vim_config.sh
├── cmd/                              # 薄命令层；引擎入口和每个子命令一个文件
│   ├── main.sh
│   ├── doctor.sh
│   ├── plan.sh
│   ├── apply.sh
│   ├── restore.sh
│   └── list_tools.sh
├── templates/shell/
│   ├── common.sh
│   ├── bash.sh
│   ├── interactive.sh
│   └── zsh.sh
├── tests/
│   ├── unit/                         # 与 lib/adapters/steps/cmd 目录一一对应
│   │   ├── lib/
│   │   ├── adapters/
│   │   ├── steps/
│   │   └── cmd/
│   ├── integration/
│   ├── fixtures/
│   └── helpers/
├── scripts/dev/
│   ├── check-layers.sh
│   └── check-size.sh
├── docs/
│   ├── ARCHITECTURE.md
│   └── specs/
│       └── workseed-design.md
├── .github/
│   ├── workflows/
│   │   ├── ci.yml
│   │   └── release.yml
│   ├── ISSUE_TEMPLATE/
│   │   ├── bug.yml
│   │   └── feature.yml
│   └── pull_request_template.md
├── AGENTS.md
├── CLAUDE.md -> AGENTS.md
├── VERSION
├── README.md
├── README.zh-CN.md
├── CONTRIBUTING.md
├── SECURITY.md
├── LICENSE
├── CHANGELOG.md
├── Makefile
└── config.example.conf
```

### 13.1 分层与机器检查

`docs/ARCHITECTURE.md` 同时服务开发者和编码 agent，定义目录职责、允许依赖和副作用边界。依赖不是一条简单链，而是以下允许矩阵：

| 调用方 | 允许依赖 |
| --- | --- |
| `cmd/` | `steps/`、`lib/` |
| `steps/` | `adapters/`、`lib/` |
| `adapters/` | `lib/` |
| `lib/manifest.sh` | `manifests/` 数据 |
| `lib/` 其他文件 | `lib/` 中更基础且不会形成环的文件 |
| `manifests/` | 不依赖任何可执行代码 |

根目录 `workseed` launcher 不装载引擎代码：它以 POSIX sh 定位满足 4.4+ 要求的 Bash，然后 `exec` 引擎入口 `cmd/main.sh`；缺少引擎 Bash 时（例如全新 macOS 上的克隆入口），输出与 bootstrap 一致的准备指引并以退出码 3 结束，不静默降级到旧 Bash。`cmd/main.sh` 负责装载 `lib/` 与选中的子命令文件；launcher 和引擎入口都不得直接调用 `steps/` 或 `adapters/`。`bootstrap.sh` 不 source 仓库文件，只允许访问当前 release 的固定资产地址。

下层目录不得引用上层函数前缀。`scripts/dev/check-layers.sh` 扫描 source 路径、函数调用前缀、`sudo`、网络命令和受保护写入位置；发现未允许依赖时 CI 失败。

函数和变量遵循强制命名空间：

- `lib/config.sh` 只定义 `ws_config_*`；`adapters/apt.sh` 只定义 `ws_apt_*`，其他文件按同样规则使用文件职责前缀。
- 跨模块全局变量必须使用 `WORKSEED_*`，初始化后尽量设为 `readonly`。
- 函数内部变量默认使用 `local`，不得创建无前缀的隐式全局变量。

新增工具只有一条标准流程：在 `manifests/tools.tsv` 增加一行，必要时在 `lib/probe.sh` 增加 `ws_probe_*` 函数，并补充对应测试。TSV 字段至少包含逻辑名、类别、Profile、各平台包名、命令名、probe 函数标识和资产映射。可执行二进制与字体资产分别记录在 `manifests/binaries.tsv` 和 `manifests/fonts.tsv`。probe 字段只是函数标识，不在 manifest 中保存可执行 Shell。源代码中的平台包名出现在 manifest 之外视为架构违规。

副作用采用允许列表：

- `adapters/` 是主引擎中唯一允许调用 sudo、系统包管理器、网络下载和 systemd 的目录；`adapters/system.sh` 承担 Docker 服务等特权系统操作。POSIX bootstrap 仅可下载 Workseed 自身 release 资产，不得承担通用安装。
- `steps/*_config.sh` 是唯一允许修改 `.zshrc`、`.bashrc`、Git 和 Vim 用户配置的目录。
- `lib/state.sh` 只能写 `XDG_STATE_HOME`，`lib/lock.sh` 只能写 `XDG_RUNTIME_DIR` 或安全临时目录；其他 `lib/` 文件不得产生持久写入。
- `adapters/binary.sh` 只能写 Workseed 缓存、临时目录和明确的用户级安装前缀，不能修改 rc 文件。
- `adapters/font_release.sh` 只能写 Workseed 缓存和用户字体目录，并可在安装完成后刷新用户字体缓存。

`scripts/dev/check-size.sh` 检查入口小于 150 行、普通源码文件不超过 600 行、函数不超过 50 行。确有协议表或静态数据例外时必须使用集中 allowlist 并写明原因，不能在源文件中随意关闭检查。

根目录 `AGENTS.md` 保持简短，只包含分层规则、函数命名空间、新增工具流程和「提交前必须通过 `make check`」四类要求，并指向 `docs/ARCHITECTURE.md`。`CLAUDE.md` 链接到同一文件，避免不同编码 agent 读取到两套规则。

### 13.2 许可证与 README

项目使用 MIT 许可证。仓库根目录的 `LICENSE` 保存完整 MIT License 文本，README 徽章和 GitHub 仓库元数据使用 `MIT` 标识。

README 采用双文件结构：

- `README.md`：英文文档，也是 GitHub 默认入口。
- `README.zh-CN.md`：简体中文文档。

两个 README 顶部提供语言切换链接，章节顺序、命令示例、默认 Profile、安全边界和支持平台保持一致。实现阶段至少包含：项目定位、最低运行条件、bootstrap 与 Git 两种安装入口、命令说明、默认工具、Docker 行为、配置方式、恢复边界、开发与测试命令、许可证。

Make 只出现在「开发与测试」章节。面向使用者的安装和运行示例不得依赖 `make`。README 中的 bootstrap URL 在发布前必须通过真实 HTTP 请求验证。

设计规格可以在内部背景中说明 Workseed 与 Upkeep 的职责区别；公开 README 不引用 Upkeep 项目名，只说明「Workseed 不负责持续更新已经安装的工具」。这样不要求外部读者了解另一个仓库。

### 13.3 开源协作文件

- `CONTRIBUTING.md` 说明本地测试、Bash 版本、代码风格、平台适配和 PR 要求。
- `SECURITY.md` 说明受支持版本、安全问题报告方式和不应公开提交的敏感信息。
- Issue 表单至少区分缺陷与功能建议，并要求填写操作系统、架构、运行模式和脱敏日志。
- PR 模板要求说明影响平台、安装来源、安全边界和已运行的验证命令。
- CI workflow 负责静态检查、单元测试和平台矩阵；release workflow 只负责已通过 CI 的 tag。

### 13.4 版本与发布

项目采用语义化版本，Git tag 格式为 `vMAJOR.MINOR.PATCH`，仓库根目录 `VERSION` 保存不带 `v` 的版本号。`CHANGELOG.md` 使用 Keep a Changelog 结构，正式发布前必须把对应版本从 `Unreleased` 移到带日期的版本章节。

GitHub Release 只能从已合并到 `main`、通过完整 CI 且 tag 与 `VERSION` 一致的提交生成。每个 release 至少包含：

```text
bootstrap.sh
workseed-vMAJOR.MINOR.PATCH.tar.gz
workseed-vMAJOR.MINOR.PATCH.tar.gz.sha256
```

release workflow 从 tag 对应源码构建归档和 checksum，不复用本地未跟踪文件。预发布版本使用 SemVer prerelease 标识，并且不更新 GitHub 的 latest stable 指针。发布准备提交负责更新 README 中的版本示例，release workflow 校验其 tag 与当前版本一致，不在构建产物中临时改写 README。

首个版本不发布 npm、Cargo 或其他语言包。若未来需要发布，应先确认并保留对应包名，不能假设 GitHub 仓库名称自动获得其他 registry 的命名权。

## 14. 测试策略

### 14.1 单元测试

单元测试框架采用 bats-core，测试文件使用 `.bats` 后缀。`tests/unit/` 与 `lib/`、`adapters/`、`steps/`、`cmd/` 一一对应。CI 固定 bats-core 版本，升级测试框架需要独立变更。测试使用临时 HOME、XDG 目录和 mock 命令覆盖：

- 平台与 CPU 架构识别；
- 配置解析、未知键、重复键和恶意 Shell 表达式；
- Profile 合并、排除项和工具依赖；
- 包名映射与同名工具验证；
- 所有工具在已安装状态下跳过安装函数；
- Docker 完整可用、daemon 停止、socket 无权限、仅缺 Compose 和完全缺失五类状态；
- `plan` 在相同输入下保持稳定；
- rc 标记块首次插入、更新、重复块拒绝和恢复；
- `.vimrc` copy / symlink / skip；
- 单项失败继续、依赖跳过和最终退出码；
- 运行记录脱敏与并发锁。

单元测试禁止调用真实 sudo、包管理器和用户 HOME。

### 14.2 集成测试

- Ubuntu 22.04 / 24.04 runner 与 Debian 12 / 13 容器：执行 `doctor`、`plan` 和受控安装子集。
- Fedora 当前版本和前一个仍受支持版本的容器：验证 DNF 包映射和 Linux 分支。
- macOS 14 与当前 GitHub Actions macOS runner：使用系统 Shell 验证 bootstrap，再使用 Homebrew Bash 验证主引擎、Homebrew 计划和 Shell 配置。
- arm64 相关逻辑通过 manifest 测试；条件允许时增加真实 arm64 runner。
- POSIX `sh` 环境：验证 `bootstrap.sh` 不使用 Bash 专属语法，且缺少 Git 和 Make 时仍能生成计划。
- 默认工具的官方二进制映射：验证资产名、架构映射、checksum、解压格式和目标命令。

下载类安装器使用固定测试版本和本地 HTTP fixture，验证校验失败、404、超时和重试边界。

### 14.3 静态检查

```bash
shellcheck -s sh workseed bootstrap.sh
find lib adapters steps cmd scripts tests -type f -name '*.sh' -exec shellcheck {} +
shfmt -d -i 4 -ci workseed bootstrap.sh lib adapters steps cmd scripts tests
scripts/dev/check-layers.sh
scripts/dev/check-size.sh
bats tests/unit
```

CI 固定按 ShellCheck、shfmt、check-layers、check-size、bats 的顺序执行，尽早阻止结构问题进入测试阶段。`make check` 在本地执行同一组门禁。任何 warning 视为失败。

## 15. 验收标准

1. 最低支持版本的 macOS、Ubuntu、Debian、Fedora 环境可以生成无阻断的默认计划。
2. 默认执行后，`rg`、`fd`、`fzf`、`bat`、`eza`、`zoxide`、`jq`、Mike Farah `yq`、`tmux`、`tldr`、`fnm`、Node.js、npm、pnpm、uv、uv 管理的 Python、Docker CLI 和 Docker Compose 均可验证。
3. 第二次执行不会重复追加 rc 内容，也不会重装或升级任何已经满足要求的工具。
4. 现有 `.zshrc`、`.bashrc`、`.vimrc` 和 Git 配置在修改前均有可定位备份。
5. `restore` 能恢复配置，但不会承诺卸载系统软件包。
6. 未启用 `ops` 时不安装网络扫描、抓包和 Linux 性能采集工具。
7. 启用 `ops` 后，macOS 自动跳过 `iotop` 和 `sysstat`，并说明平台限制。
8. 全程不使用 sudo pip、sudo npm、`--break-system-packages` 或 `curl | sudo sh`。
9. 运行日志不包含 token、私钥、认证文件内容或完整环境变量。
10. macOS 的 bootstrap / launcher 在系统 Shell 下通过测试，主引擎只在 Bash 4.4+ 下运行。
11. Docker 已安装但 daemon 停止或 socket 无权限时，计划中不得出现 Docker 重装动作。
12. 机器缺少 Git 和 Make 时，`bootstrap.sh` 仍能下载主程序并进入 `doctor` / `plan`。
13. `README.md` 与 `README.zh-CN.md` 内容对应，安装示例均不要求 Make。
14. 根目录包含完整 MIT License 文本，仓库元数据标识为 MIT。
15. P0 不安装或启用 Corepack；发现已有 Corepack 时只报告兼容状态。
16. release 资产包含版本化归档和 checksum，README 示例固定到实际 tag，不引用 raw `main`。
17. `GIT_DELTA=prompt` 在 `--yes` 和非 TTY 环境中跳过并输出 `WARN`。
18. bats-core 单元测试、最低系统版本矩阵和默认工具二进制映射均进入 CI。
19. 仓库包含 `CONTRIBUTING.md`、`SECURITY.md`、Issue 表单、PR 模板、CI 和 release workflow。
20. 配置、状态、缓存、安装数据和运行时文件分别遵循 XDG_CONFIG_HOME、XDG_STATE_HOME、XDG_CACHE_HOME、XDG_DATA_HOME、XDG_RUNTIME_DIR。
21. 退出码 0、1、2、3 的语义在所有子命令中一致，并由测试覆盖。
22. `doctor --json` 和 `plan --json` 输出稳定 JSON；仅 `doctor` 和 `plan` 接受 `--json`，其他子命令传入时返回退出码 2。
23. `build-toolchain` 的 CLT、APT 和 DNF 映射只存在于 manifest 数据中。
24. CI 能拒绝反向依赖、越界 sudo / 网络 / 配置写入、错误函数前缀、超长文件和超长函数。

## 16. 实现优先级

### P0：安全的默认初始化

- CLI、平台检测、配置解析、`doctor`、`plan` 和执行器；
- `lib/`、`manifests/`、`adapters/`、`steps/`、`cmd/` 分层骨架及 `docs/ARCHITECTURE.md`；
- POSIX `bootstrap.sh` 与最低前置条件检查；
- Homebrew、APT、DNF 适配器，以及全部默认工具的官方二进制映射；
- `base`、`shell`、`node`、`python`、`containers` Profile；
- Shell 标记块、备份、状态记录和幂等执行；
- MIT `LICENSE`、英文 README 和简体中文 README；
- `CONTRIBUTING.md`、`SECURITY.md`、Issue / PR 模板；
- `AGENTS.md`、`CLAUDE.md` 链接、check-layers 和 check-size；
- bats-core、最低系统版本 CI 矩阵和 release workflow。

### P1：恢复与个人配置

- `restore`；
- `.vimrc` 导入；
- Git 可选配置；
- RHEL 兼容验证；

### P2：增强工具

- `ops` 和 `extras` Profile；
- `ops`、`extras` 和后续新增工具的官方二进制映射；
- arm64 集成测试；
- 安装报告和更细的冲突诊断。

## 17. 明确推迟的设计

- 是否加入 Fish、Windows / WSL、Arch Linux；
- 是否提供远程 Profile 仓库；
- 是否与 Upkeep 建立命令级集成；
- 除 Docker Desktop 外，是否管理其他 GUI 应用、编辑器插件和字体；
- 是否提供软件卸载命令；
- 是否对下载版本提供集中 lock manifest。

这些能力不应阻塞首个可用版本。

## 18. 参考资料

- fnm 官方文档：<https://github.com/Schniz/fnm>
- uv Python 管理：<https://docs.astral.sh/uv/guides/install-python/>
- pnpm 安装文档：<https://pnpm.io/installation>
- pnpm 项目版本处理策略：<https://pnpm.io/settings#pmonfail>
- pnpm 安装方式讨论：<https://github.com/orgs/pnpm/discussions/9044>
- Corepack 分发范围：<https://github.com/nodejs/corepack>
- bats-core：<https://github.com/bats-core/bats-core>
- Mike Farah yq：<https://github.com/mikefarah/yq>
- tldr-pages 官方客户端说明：<https://github.com/tldr-pages/tldr>
- tlrc Homebrew Formula：<https://formulae.brew.sh/formula/tlrc>
- Docker Desktop for Mac：<https://docs.docker.com/desktop/setup/install/mac-install/>
- Docker Engine for Debian：<https://docs.docker.com/engine/install/debian/>
- Docker Engine for Fedora：<https://docs.docker.com/engine/install/fedora/>
- Docker Linux 安装后配置：<https://docs.docker.com/engine/install/linux-postinstall/>
- Homebrew 安装要求：<https://github.com/Homebrew/brew/blob/main/docs/Installation.md>
