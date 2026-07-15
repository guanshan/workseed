# Workseed

[![CI](https://github.com/guanshan/workseed/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/guanshan/workseed/actions/workflows/ci.yml)
[![Release](https://github.com/guanshan/workseed/actions/workflows/release.yml/badge.svg)](https://github.com/guanshan/workseed/actions/workflows/release.yml)
[![Latest Release](https://img.shields.io/github/v/release/guanshan/workseed?display_name=tag)](https://github.com/guanshan/workseed/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platforms: macOS | Linux](https://img.shields.io/badge/Platforms-macOS%20%7C%20Linux-lightgrey.svg)

[English](README.md) | [简体中文](README.zh-CN.md)

Workseed bootstraps a consistent development environment on macOS, Ubuntu/Debian, Fedora/RHEL, and TencentOS Server. It installs missing developer tools and safely adds shell configuration; healthy existing tools are preserved and never upgraded. Workseed does not continuously update installed software.

## Requirements

The bootstrap path requires POSIX `sh`, HTTPS CA certificates, DNS/network access, and either curl or wget. The engine requires Bash 4.4+. macOS requires 14+ and Xcode Command Line Tools; Linux support starts at Ubuntu 22.04, Debian 12, Fedora's current/previous supported release, RHEL-compatible 9, and TencentOS Server 4.

## Install

```sh
WORKSEED_VERSION=v0.1.6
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

`doctor` checks the machine without modification. `plan` previews resolved actions. `apply` regenerates and freezes a plan before confirmation. `restore` restores configuration files but never uninstalls software. `list-tools`, `version`, and `help` provide reference information. Doctor and plan support `--json`; plan, apply, and list-tools accept either `--preset` or `--profile`.

## Presets

Presets are named Profile combinations. The default is `standard`, preserving the existing `workseed apply` behavior.

| Preset | Profiles | Purpose |
| --- | --- | --- |
| `basic` | `base,shell` | Core system and terminal tools |
| `standard` | `base,shell,node,python,containers` | Default development environment |
| `full` | `base,shell,node,python,containers,interactive,extras` | Standard environment plus Starship and optional runtimes/editors |

```sh
./workseed plan --preset full
./workseed apply --preset full
```

The `full` Preset does not include `ops` or `personal`; select those Profiles explicitly. `--preset` and `--profile` are mutually exclusive.

## Profiles and installed software

Workseed installs only missing items. The `standard` Preset enables `base,shell,node,python,containers`; the remaining Profiles are opt-in or included through `full`. Manifest names are shown below because Homebrew, APT, and DNF package names differ.

| Profile | Enabled | Software and tools |
| --- | --- | --- |
| `base` | Default | `git`, `curl`, `wget`, `ca-certificates`, `openssl`, `gnupg`, `lsof`, `rsync`, `vim`, `build-toolchain`, `unzip`, `zip`, `tar` |
| `shell` | Default | `ripgrep`, `fd`, `fzf`, `bat`, `eza`, `git-delta`, `zoxide`, `direnv`, `ncdu`, `duf`, `dust`, `shellcheck`, `shfmt`, `jq`, `yq`, `sqlite3`, `pv`, `btop`, `procs`, `hyperfine`, `tmux`, `tlrc` |
| `node` | Default | `fnm`, `node`, `npm`, `pnpm`, `corepack` |
| `python` | Default | `uv`, `python` |
| `containers` | Default | `docker-repo-tools`, `docker`, `buildx`, `compose` |
| `interactive` | `full` | `fontconfig`, `nerd-font`, `starship` |
| `ops` | Opt-in | `nmap`, `tcpdump`, `mtr`, `socat`, `iperf3`, `iotop`, `sysstat` |
| `extras` | Opt-in | `rust`, `bun`, `gh`, `neovim` |
| `personal` | Opt-in | Empty by default; add tools with `EXTRA_TOOLS` in the configuration file. |

`build-toolchain` represents Xcode Command Line Tools on macOS and the corresponding compiler/build packages on Linux. Node.js is installed through fnm; npm and corepack are supplied with Node.js, while pnpm is installed separately when missing. On macOS, Docker Desktop supplies Docker, buildx, and Compose; `docker-repo-tools` applies only to supported Linux distributions. The `ops` Profile skips `iotop` and `sysstat` on macOS.

The `interactive` Profile preserves any detected Nerd Font. Otherwise it installs FiraCode Nerd Font, then enables Starship for Bash and Zsh through Workseed's managed shell files. Workseed does not overwrite `starship.toml` or change the selected font in a terminal application.

## Docker behavior

Workseed preserves a healthy Docker installation. A stopped daemon or socket permission problem produces guidance, not a reinstall. macOS uses Docker Desktop; Linux uses supported Docker Engine packages. Workseed never adds an account to the `docker` group automatically.

## Configuration and recovery

Copy `config.example.conf` to `${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf`. Select a named combination with `PRESET`, or replace it with an explicit `PROFILES` value; the two keys cannot appear together. The parser accepts only documented `KEY=VALUE` entries and never executes the file. Every modified configuration file is backed up under `${XDG_STATE_HOME:-$HOME/.local/state}/workseed/runs/`. Restore refuses files changed after apply.

Directly downloaded release assets are verified against SHA-256 values pinned in the manifests. Workseed records the upstream digest when one is available; otherwise the reviewed release asset is hashed before its value is pinned. These checks detect corruption and unexpected asset replacement, but do not prove source authenticity if the upstream account or release process is compromised.

## Development

Install bats-core 1.12.0, ShellCheck, and shfmt, then run `make check`. See [Architecture](docs/ARCHITECTURE.md) and [Contributing](CONTRIBUTING.md).

## License

MIT. See [LICENSE](LICENSE).
