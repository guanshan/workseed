# Contributing

Workseed requires Bash 4.4+ for engine development. Add tools through `manifests/tools.tsv`, keep privileged/network effects inside adapters, and preserve platform-specific behavior with fixtures. Run `make check` before opening a pull request. Pull requests should state affected platforms, installation sources, security implications, and verification commands.

Fedora support is currently pinned to Fedora 43 and 44 in `lib/platform.sh`. Review that allowlist whenever Fedora releases a new version or an existing version reaches end of life, then update the container matrix and platform fixtures in the same pull request.
