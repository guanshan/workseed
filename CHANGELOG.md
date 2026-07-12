# Changelog

All notable changes follow Keep a Changelog and Semantic Versioning.

## [Unreleased]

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
