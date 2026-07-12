# Workseed Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete Workseed developer-machine initializer defined by `docs/specs/workseed-design.md`, covering P0, P1, and P2 while excluding section 17's explicitly deferred features.

**Architecture:** A POSIX launcher/bootstrap hands off to a Bash 4.4+ engine. Thin commands orchestrate focused steps, adapters own privileged/network side effects, libraries own pure parsing/planning/state primitives, and TSV manifests are the only source of platform package and binary mappings.

**Tech Stack:** POSIX sh, Bash 4.4+, bats-core, ShellCheck, shfmt, Make, GitHub Actions.

## Global Constraints

- Support macOS 14+, Ubuntu 22.04+, Debian 12+, current/previous Fedora, and RHEL-compatible 9 on x86_64 and arm64.
- `workseed` and `bootstrap.sh` are POSIX sh; the engine requires Bash 4.4+.
- Never use `curl | sudo sh`, sudo npm/pip, `--break-system-packages`, or write credentials/log full environments.
- Installed healthy tools are always kept; Workseed never upgrades them.
- Exit codes are stable: 0 success/warnings, 1 execution failure, 2 usage/config error, 3 blocked before mutation.
- All persistent locations follow the XDG paths in section 10.1 of the specification.
- Platform package names exist only in `manifests/tools.tsv`.
- Source files stay below 600 lines, functions below 50 lines, and the two POSIX entrypoints below 150 lines.

---

### Task 1: Repository contract and test harness

**Files:** Create `AGENTS.md`, `CLAUDE.md`, `VERSION`, `Makefile`, `scripts/dev/check-layers.sh`, `scripts/dev/check-size.sh`, `tests/helpers/load.bash`, and initial structural bats tests.

**Interfaces:** Produces `make check`, layer/size gates, fixture HOME/XDG setup, and the source-tree contract used by all later tasks.

- [x] Write bats tests asserting required root files, executable entrypoints, symlinked `CLAUDE.md`, and `VERSION=0.1.0`.
- [x] Run the tests and confirm they fail because the files do not exist.
- [x] Add the repository contract, Make targets, test helper, and structural scripts with explicit allowlists from section 13.1.
- [x] Run structural tests, `scripts/dev/check-layers.sh`, and `scripts/dev/check-size.sh`; expect success.

### Task 2: Output, errors, platform, and configuration

**Files:** Create `lib/output.sh`, `lib/error.sh`, `lib/platform.sh`, `lib/config.sh`; test under `tests/unit/lib/`.

**Interfaces:** Produces `ws_output_status`, `ws_error_usage`, `ws_platform_detect`, `ws_platform_normalize_arch`, `ws_config_defaults`, `ws_config_load`, and validated `WORKSEED_CONFIG_*` values.

- [x] Add failing bats cases for Linux/macOS identification, `ID_LIKE`, architecture aliases, unsupported systems, every accepted config value, unknown/duplicate keys, safe `$HOME` expansion, and rejection of shell expressions.
- [x] Run the focused tests and verify failures.
- [x] Implement pure parsers/detectors without network, sudo, or persistent writes.
- [x] Run focused tests and verify all pass.

### Task 3: Manifest, profiles, probes, and immutable plans

**Files:** Create `manifests/tools.tsv`, `manifests/profiles.conf`, `lib/manifest.sh`, `lib/probe.sh`, `lib/plan.sh`; add matching unit tests and fixtures.

**Interfaces:** Produces logical-tool records, profile resolution, `ws_probe_tool`, Docker/runtime probes, plan rows with status/action/source/sudo/note, dependency ordering, and stable TSV rendering.

- [x] Add failing tests covering all base/shell/node/python/containers/ops/extras tools, exclusions/extras, platform skips, installed-tool KEEP behavior, Mike Farah yq v4, `batcat`/`fdfind`, Docker's five states, and deterministic plans.
- [x] Populate one TSV row per logical tool, including APT/DNF/Brew packages, command names, probe IDs, dependencies, and binary metadata for every default tool plus ops/extras.
- [x] Implement manifest/profile resolution, health probes, dependency-aware planning, blocked detection, and text/JSON renderers.
- [x] Run all manifest/probe/plan tests and verify pass.

### Task 4: Package and binary adapters

**Files:** Create `adapters/brew.sh`, `adapters/apt.sh`, `adapters/dnf.sh`, `adapters/binary.sh`, `adapters/system.sh`; add adapter tests and local HTTP fixtures.

**Interfaces:** Produces batched system installs, retrying HTTPS downloads, SHA-256 verification, archive extraction, user-prefix atomic installs, compatibility links, Docker service actions, and adapter result records.

- [x] Add failing tests with mocked commands for package batching, no-op installed packages, sudo command previews, binary architecture/asset resolution, checksum mismatch, 404/timeout, and atomic install cleanup.
- [x] Implement adapters so all sudo/network/systemd calls remain in this directory and all package names come from manifest fields.
- [x] Run adapter tests and confirm no test invokes real sudo, package managers, network, or the real HOME.

### Task 5: State, backup, locking, and restore primitives

**Files:** Create `lib/state.sh`, `lib/lock.sh`; add tests under `tests/unit/lib/`.

**Interfaces:** Produces run IDs, frozen `plan.tsv`, redacted `result.tsv`, checksums, atomic backup/write helpers, Linux flock/macOS mkdir locks, stale-lock handling, and guarded restore operations.

- [x] Add failing tests for XDG paths, atomic backups, checksum drift refusal, sensitive-value redaction, concurrent lock rejection, stale PID recovery, and latest/explicit run lookup.
- [x] Implement state and lock primitives constrained to XDG state/runtime roots.
- [x] Run focused tests and verify pass.

### Task 6: Node, Python, and Docker steps

**Files:** Create `steps/node.sh`, `steps/python.sh`, `steps/docker.sh`; add step tests.

**Interfaces:** Produces dependency-aware plan/apply functions for fnm→Node/npm→pnpm, uv→managed Python, and partial Docker installation/service handling.

- [x] Add failing tests for existing non-fnm Node PATH warning, fnm LTS resolution, pnpm standalone/npm selection, rc isolation, Corepack report-only behavior, uv stable Python, and Docker partial-state actions.
- [x] Implement orchestration using adapters exclusively; preserve healthy existing installations and record resolved versions/sources.
- [x] Run step tests and verify pass.

### Task 7: Shell, Vim, and Git configuration

**Files:** Create `templates/shell/common.sh`, `templates/shell/bash.sh`, `templates/shell/zsh.sh`, `steps/shell_config.sh`, `steps/vim_config.sh`, `steps/git_config.sh`; add step tests.

**Interfaces:** Produces marker-block planning/apply/restore, generated shell fragments, completion generation, Vim copy/symlink/skip, and conflict-safe optional Git settings including delta prompt rules.

- [x] Add failing tests for first insert, idempotent replacement, duplicate-marker refusal, Bash login guidance, all Vim modes, Git preservation/backups, and `GIT_DELTA=prompt` under `--yes`/CI/non-TTY.
- [x] Implement atomic configuration through state backups; never log Git identity or credential values.
- [x] Run focused tests and verify pass.

### Task 8: CLI commands and executor

**Files:** Create `cmd/main.sh`, `cmd/doctor.sh`, `cmd/plan.sh`, `cmd/apply.sh`, `cmd/restore.sh`, `cmd/list_tools.sh`, plus command tests.

**Interfaces:** Implements every command in section 7, `doctor --json`, `plan --json`, frozen apply plans, confirmation, continuation after independent failures, dependency skips, summaries, and exit codes 0/1/2/3.

- [x] Add failing tests for command parsing, help/version, profile/config flags, JSON schemas, confirmations, blocked refusal, failure continuation, restore drift refusal, and stable exit codes.
- [x] Implement thin command dispatch and orchestration; reject unsupported flags consistently.
- [x] Run command tests and verify pass.

### Task 9: POSIX launcher and release bootstrap

**Files:** Create executable `workseed`, `bootstrap.sh`; add POSIX/integration tests.

**Interfaces:** Launcher locates Bash 4.4+ and execs `cmd/main.sh`; bootstrap validates prerequisites, confirms CLT/Homebrew/modern Bash preparation, downloads fixed-tag assets/checksum, installs atomically, then runs doctor/plan.

- [x] Add failing tests under POSIX sh for Bash discovery, exit 3 guidance, curl/wget selection, tag validation, checksum failure, cleanup, symlink preservation, and absence of Git/Make assumptions.
- [x] Implement both entrypoints under 150 lines without sourcing repository files from bootstrap.
- [x] Run `dash -n`, `bash --posix -n`, ShellCheck `-s sh`, and integration tests; expect success.

### Task 10: User and maintainer documentation

**Files:** Create `README.md`, `README.zh-CN.md`, `docs/ARCHITECTURE.md`, `config.example.conf`, `CONTRIBUTING.md`, `SECURITY.md`, `LICENSE`, `CHANGELOG.md`.

**Interfaces:** Documents matching bilingual install/command/profile/security/restore/development content and the enforceable dependency/side-effect matrix.

- [x] Add documentation tests checking matching headings/commands, pinned `v0.1.0` release URLs, MIT text, every config key, and no public Upkeep reference.
- [x] Write concise English and Chinese documentation with user examples that never require Make.
- [x] Run documentation tests and markdown/link checks available locally.

### Task 11: Open-source automation and release assets

**Files:** Create `.github/workflows/ci.yml`, `.github/workflows/release.yml`, issue forms, and PR template; add workflow validation tests.

**Interfaces:** CI pins bats-core and runs ShellCheck→shfmt→layers→size→bats across supported matrices; release validates tag/VERSION/README and publishes bootstrap, versioned archive, and checksum.

- [x] Add failing static tests for required matrices, pinned action revisions/tool versions, tag guards, archive names, prerelease behavior, and template fields.
- [x] Implement workflows and templates without secrets in logs.
- [x] Parse YAML and run workflow static tests; expect pass.

### Task 12: Full acceptance verification

**Files:** Complete `tests/integration/` and any missing focused tests discovered by the acceptance matrix.

**Interfaces:** Every acceptance criterion in section 15 maps to at least one automated test or an explicitly documented environment-only check.

- [x] Build a 24-row acceptance-to-test map and add any missing tests before changing implementation.
- [x] Run `make check` twice from a clean temporary HOME and confirm identical second-run plans contain no repeated configuration/install actions.
- [x] Run safe `doctor`, `plan`, `list-tools`, JSON, config-error, unsupported-platform fixture, and restore integration scenarios.
- [x] Review output for warnings and sensitive data; treat every warning as a failure unless it is an intentional tested Workseed status.

