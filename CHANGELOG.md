# Changelog

All notable changes follow Keep a Changelog and Semantic Versioning.

## [Unreleased]

## [0.1.6] - 2026-07-13

### Added

- Add `basic`, `standard`, and `full` Presets while preserving the existing default Profile selection.
- Add an opt-in `interactive` Profile that installs Starship and a Nerd Font when needed, then enables Starship through managed Bash and Zsh configuration.

## [0.1.5] - 2026-07-13

### Fixed

- Reject missing explicit configuration files and empty explicit Profile or restore run values instead of using defaults.
- Stop apply before configuration changes when run state cannot be created or recorded.
- Roll back managed configuration through checked atomic replacement when backup or after-checksum recording fails.
- Restore configuration through checked, same-directory atomic replacement without deleting the current file on copy failure.
- Restore an rc file to absence when Workseed created it during apply.
- Apply optional Git pager settings atomically so a failed substep leaves the previous configuration intact.
- Preserve binary and runtime installer failures, verify pnpm health, and install raw and archived binaries atomically.
- Repair Docker Desktop command links on macOS without replacing unmanaged files or leaving partial link sets.
- Require Homebrew before a macOS installation plan can proceed.
- Escape JSON control characters from external diagnostic output.
- Preserve shell aliases defined before the Workseed managed block.
- Keep release assets in a draft until uploaded assets and bootstrap installation pass end-to-end validation.
- Keep an empty `personal` Profile from generating a synthetic package installation row.
- Preserve all six plan fields in JSON output when a configuration source is absent.
- Claim the fallback lock directory atomically on systems without `flock`, and remove it if PID recording fails.
- Isolate runtime tests from host-installed Node.js tools.
- Reject malformed bootstrap version strings that only resemble SemVer tags.

### Changed

- Pin GitHub checkout actions to an immutable commit and disable persisted release checkout credentials.
- Run the full test suite in native macOS mode and apply an isolated personal configuration in macOS CI.

## [0.1.4] - 2026-07-12

### Fixed

- Keep the release end-to-end version assertion scoped to the publish step.

## [0.1.3] - 2026-07-12

### Fixed

- Resolve the installed launcher symlink before locating Workseed runtime files.
- Propagate bootstrap doctor and plan failures to the caller.

## [0.1.2] - 2026-07-12

### Fixed

- Download bootstrap release assets from the published `guanshan/workseed` repository.

## [0.1.1] - 2026-07-12

### Added

- Run the Node Profile apply path on isolated Apple Silicon and Intel macOS CI runners.

### Fixed

- Keep fnm in the managed XDG directory on macOS instead of falling back to Homebrew.
- Require an fnm-managed Node.js LTS even when a system Node.js is already installed.
- Add the pnpm standalone `bin` directory to PATH.
- Keep tests and workflows portable across supported Linux, Apple Silicon, and Intel macOS runners.

## [0.1.0] - 2026-07-12

### Added

- Initial Workseed implementation.
