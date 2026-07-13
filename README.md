# Workseed

[![CI](https://github.com/guanshan/workseed/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/guanshan/workseed/actions/workflows/ci.yml)
[![Release](https://github.com/guanshan/workseed/actions/workflows/release.yml/badge.svg)](https://github.com/guanshan/workseed/actions/workflows/release.yml)
[![Latest Release](https://img.shields.io/github/v/release/guanshan/workseed?display_name=tag)](https://github.com/guanshan/workseed/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platforms: macOS | Linux](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux-lightgrey.svg)

[English](README.md) | [简体中文](README.zh-CN.md)

Workseed bootstraps a consistent development environment on macOS, Ubuntu/Debian, and Fedora/RHEL. It installs missing developer tools and safely adds shell configuration; healthy existing tools are preserved and never upgraded. Workseed does not continuously update installed software.

## Requirements

The bootstrap path requires POSIX `sh`, HTTPS CA certificates, DNS/network access, and either curl or wget. The engine requires Bash 4.4+. macOS requires 14+ and Xcode Command Line Tools; Linux support starts at Ubuntu 22.04, Debian 12, Fedora's current/previous supported release, and RHEL-compatible 9.

## Install

```sh
WORKSEED_VERSION=v0.1.5
curl -fL -o bootstrap.sh "https://github.com/guanshan/workseed/releases/download/${WORKSEED_VERSION}/bootstrap.sh"
sh bootstrap.sh --version "${WORKSEED_VERSION}"
```

With an existing Git installation:

```sh
git clone https://github.com/guanshan/workseed.git
cd workseed
./workseed doctor
./workseed plan
./workseed apply
```

## Commands

`doctor` checks the machine without modification. `plan` previews resolved actions. `apply` regenerates and freezes a plan before confirmation. `restore` restores configuration files but never uninstalls software. `list-tools`, `version`, and `help` provide reference information. Doctor and plan support `--json`.

## Profiles and installed software

Workseed installs only missing items. The default Profiles are `base,shell,node,python,containers`; `ops` and `extras` are opt-in. Manifest names are shown below because Homebrew, APT, and DNF package names differ.

| Profile | Enabled | Software and tools |
| --- | --- | --- |
| `base` | Default | `git`, `curl`, `wget`, `ca-certificates`, `openssl`, `gnupg`, `lsof`, `rsync`, `vim`, `build-toolchain`, `unzip`, `zip`, `tar` |
| `shell` | Default | `ripgrep`, `fd`, `fzf`, `bat`, `eza`, `git-delta`, `zoxide`, `direnv`, `ncdu`, `duf`, `dust`, `shellcheck`, `shfmt`, `jq`, `yq`, `sqlite3`, `pv`, `btop`, `procs`, `hyperfine`, `tmux`, `tlrc` |
| `node` | Default | `fnm`, `node`, `npm`, `pnpm`, `corepack` |
| `python` | Default | `uv`, `python` |
| `containers` | Default | `docker-repo-tools`, `docker`, `buildx`, `compose` |
| `ops` | Opt-in | `nmap`, `tcpdump`, `mtr`, `socat`, `iperf3`, `iotop`, `sysstat` |
| `extras` | Opt-in | `rust`, `bun`, `gh`, `neovim` |
| `personal` | Opt-in | Empty by default; add tools with `EXTRA_TOOLS` in the configuration file. |

`build-toolchain` represents Xcode Command Line Tools on macOS and the corresponding compiler/build packages on Linux. Node.js is installed through fnm; npm and corepack are supplied with Node.js, while pnpm is installed separately when missing. On macOS, Docker Desktop supplies Docker, buildx, and Compose; `docker-repo-tools` applies only to supported Linux distributions. The `ops` Profile skips `iotop` and `sysstat` on macOS.

## Docker behavior

Workseed preserves a healthy Docker installation. A stopped daemon or socket permission problem produces guidance, not a reinstall. macOS uses Docker Desktop; Linux uses supported Docker Engine packages. Workseed never adds an account to the `docker` group automatically.

## Configuration and recovery

Copy `config.example.conf` to `${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf`. The parser accepts only documented `KEY=VALUE` entries and never executes the file. Every modified configuration file is backed up under `${XDG_STATE_HOME:-$HOME/.local/state}/workseed/runs/`. Restore refuses files changed after apply.

Downloaded release assets are verified with SHA-256 when an upstream digest is available. A digest published through the same release process detects corruption and unexpected asset replacement, but it does not prove source authenticity if the upstream account or release process is compromised.

## Development

Install bats-core 1.12.0, ShellCheck, and shfmt, then run `make check`. See [Architecture](docs/ARCHITECTURE.md) and [Contributing](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
