# Changelog

All notable changes follow Keep a Changelog and Semantic Versioning.

## [Unreleased]

### Fixed

- Keep an empty `personal` Profile from generating a synthetic package installation row.
- Preserve all six plan fields in JSON output when a configuration source is absent.
- Claim the fallback lock directory atomically on systems without `flock`.
- Isolate runtime tests from host-installed Node.js tools.
- Reject malformed bootstrap version strings that only resemble SemVer tags.

### Changed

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
