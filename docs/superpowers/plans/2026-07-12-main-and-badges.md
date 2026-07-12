# Main Branch and README Badges Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish Workseed on `main` with truthful README badges and a clean cross-platform CI matrix.

**Architecture:** Keep runtime behavior unchanged. Make tests independent of runner-installed tools, keep checksum behavior behind the existing binary adapter, and treat GitHub workflow state as the source for README status badges.

**Tech Stack:** Bash 4.4+, bats-core 1.12.0, ShellCheck, shfmt, GitHub Actions, Markdown.

## Global Constraints

- Preserve the dependency and side-effect matrix in `docs/ARCHITECTURE.md`.
- Do not add platform package names to executable source.
- English and Simplified Chinese README sections and badges remain aligned.
- Every warning in local or CI verification is a failure to resolve or explicitly account for.

---

### Task 1: Reproduce and fix lint portability

**Files:**
- Modify: `lib/platform.sh`
- Modify: `adapters/docker_repo.sh`
- Test: `.github/workflows/ci.yml`

**Interfaces:**
- Consumes: `ws_platform_normalize_arch [arch]`, `ws_docker_repo_codename [path]`.
- Produces: the same public behavior without ShellCheck optional-argument ambiguity.

- [ ] Run ShellCheck 0.9 and current ShellCheck against both files and confirm `SC2119/SC2120`.
- [ ] Refactor callers to pass explicit default arguments.
- [ ] Run `make lint` and confirm no diagnostics.

### Task 2: Make tests independent of macOS and runner software

**Files:**
- Modify: `tests/unit/adapters.bats`
- Modify: `tests/unit/binary_manifest.bats`
- Modify: `tests/unit/safety.bats`
- Modify: `tests/unit/docker_apply.bats`
- Modify: `tests/unit/exit_codes.bats`
- Modify: `tests/unit/plan_accuracy.bats`

**Interfaces:**
- Consumes: `ws_binary_checksum PATH` and `WORKSEED_FORCE_MISSING`.
- Produces: deterministic tests on Linux and macOS regardless of installed Docker, runtimes, and fallback tools.

- [ ] Add or tighten assertions that fail when GNU-only checksum commands or ambient installed tools influence tests.
- [ ] Run focused bats files and confirm the CI symptoms reproduce.
- [ ] Replace direct `sha256sum` calls with `ws_binary_checksum`; set `WORKSEED_FORCE_MISSING` per test.
- [ ] Run focused bats files and confirm all pass.

### Task 3: Modernize CI and README metadata

**Files:**
- Modify: `.github/workflows/ci.yml`
- Modify: `.github/workflows/release.yml`
- Modify: `README.md`
- Modify: `README.zh-CN.md`
- Test: `tests/integration/repository.bats`

**Interfaces:**
- Consumes: repository `guanshan/workseed`, workflows `CI` and `Release`.
- Produces: linked status, release, license, and platform badges.

- [ ] Add failing repository assertions for current checkout actions, badge parity, and repository URLs.
- [ ] Run `bats tests/integration/repository.bats` and confirm failure.
- [ ] Upgrade checkout actions, isolate Homebrew tap noise safely, add identical badge rows, and replace stale repository URLs.
- [ ] Run the repository tests and confirm they pass.

### Task 4: Verify, publish main, and observe CI

**Files:**
- Verify all modified files.

**Interfaces:**
- Consumes: completed local changes.
- Produces: remote `main`, GitHub default branch `main`, and a completed CI run.

- [ ] Run `make check && scripts/dev/check-binary-assets.sh && git diff --check`; require exit 0 and no warning.
- [ ] Commit the focused fixes and documentation.
- [ ] Rename the current branch to `main`, push it, and set the GitHub default branch to `main`.
- [ ] Watch the complete CI run and inspect any failed job logs before further changes.
