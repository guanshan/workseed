# macOS Apply CI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Run the Node Profile apply path on real Apple Silicon and Intel macOS GitHub runners.

**Architecture:** Add a dedicated CI job isolated with temporary HOME/XDG directories. Exercise only the runtime installation path and verify both installed commands and idempotent re-application.

**Tech Stack:** GitHub Actions, Bash 4.4+, fnm, Node.js, npm, pnpm, bats-core.

## Global Constraints

- Do not install Docker Desktop or the default Profile.
- Do not write into the runner account's real HOME or XDG directories.
- Keep the existing check, container, and arm64 jobs unchanged.

---

### Task 1: Specify the macOS apply job

**Files:**
- Modify: `tests/integration/repository.bats`
- Modify: `.github/workflows/ci.yml`

**Interfaces:**
- Consumes: `workseed apply --profile node --yes` and fnm's `env --shell bash` output.
- Produces: `macos-apply` job for `macos-14` and `macos-15-intel`.

- [ ] Add repository assertions for the job name, matrix runners, temporary HOME/XDG directories, two apply invocations, and fnm/Node.js/npm/pnpm validation.
- [ ] Run `bats tests/integration/repository.bats` and confirm the new assertion fails.
- [ ] Add the minimal workflow job satisfying the assertions.
- [ ] Run the focused test and `make check`; require all checks to pass.
- [ ] Commit, push `main`, and watch both macOS apply matrix jobs to completion.
