#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/runtime.sh"
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/binary_release.sh"

ws_extras_apply() {
    local platform=$1 arch=$2 plan=$3 status _tool _action source _sudo _note failed=0
    while IFS=$'\t' read -r status _tool _action source _sudo _note; do
        [[ $status == install ]] || continue
        case "$source" in
            runtime:rust) ws_runtime_install_rust || failed=1 ;;
            binary:bun) ws_binary_release_install bun "$platform" "$arch" || failed=1 ;;
        esac
    done <<<"$plan"
    return "$failed"
}
