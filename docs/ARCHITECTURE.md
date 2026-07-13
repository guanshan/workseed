# Architecture

Workseed uses a two-stage shell architecture. The POSIX `workseed` launcher and `bootstrap.sh` run on a nearly blank machine; all planning and execution run under Bash 4.4 or newer.

## Dependency rules

| Caller | Allowed dependencies |
| --- | --- |
| `cmd/` | `steps/`, `lib/` |
| `steps/` | `adapters/`, `lib/` |
| `adapters/` | `lib/` |
| `lib/manifest.sh` | `manifests/` data |
| other `lib/` modules | lower-level `lib/` modules without cycles |
| `manifests/` | none |

Only adapters may invoke package managers, sudo, network downloads, font cache refreshes, or systemd. Configuration steps exclusively modify shell, Vim, and Git user configuration. State and lock modules only write their corresponding XDG roots. Binary adapters may write cache, temporary directories, and the user installation prefix. Font adapters may additionally write the user font directory.

## Execution

Each mutating command detects the platform, parses the restricted configuration format, resolves a Preset or explicit Profiles, probes installed tools, freezes a plan, confirms it, takes a per-user lock, creates a run record, executes independent actions, validates results, and writes a summary. Restore uses recorded before/after checksums and refuses to overwrite later manual edits.
