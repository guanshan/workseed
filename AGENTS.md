# Workseed agent rules

- Follow the dependency and side-effect matrix in `docs/ARCHITECTURE.md`.
- Prefix functions by file responsibility (`ws_config_*`, `ws_apt_*`, and so on); cross-module globals use `WORKSEED_*`.
- Add tools through `manifests/tools.tsv`; platform package names must not appear in executable source.
- Run `make check` before handing off changes.
