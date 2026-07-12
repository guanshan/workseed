#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/runtime.sh"

ws_node_has() {
    [[ ",${WORKSEED_FORCE_MISSING:-}," == *",$1,"* ]] && return 1
    command -v "$1" >/dev/null 2>&1
}

ws_node_has_managed_node() {
    local current
    ws_node_has fnm || return 1
    current=$(fnm current 2>/dev/null) || return 1
    [[ -n $current && $current != system && $current != none ]]
}

ws_node_apply() {
    local method=${1:-auto} platform=${2:-$WORKSEED_PLATFORM} arch=${3:-$WORKSEED_ARCH}
    if ! ws_node_has fnm; then
        if ! ws_runtime_install_fnm; then
            ws_output_status SKIP "Node.js skipped because fnm failed"
            ws_output_status SKIP "pnpm skipped because fnm failed"
            return 1
        fi
    fi
    if ! ws_node_has_managed_node; then ws_runtime_fnm_lts || return 1; fi
    if ! ws_node_has pnpm; then
        if [[ $method == auto ]]; then
            if [[ $platform == macos && $arch == x86_64 ]]; then method=npm; else method=standalone; fi
        fi
        ws_runtime_install_pnpm "$method" || return 1
    fi
    if ws_node_has corepack; then ws_output_status KEEP "Corepack detected; no changes made"; fi
}
