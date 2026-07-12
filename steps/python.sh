#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/runtime.sh"

ws_python_has() {
    [[ ",${WORKSEED_FORCE_MISSING:-}," == *",$1,"* ]] && return 1
    command -v "$1" >/dev/null 2>&1
}

ws_python_apply() {
    if ! ws_python_has uv; then ws_runtime_install_uv || return 1; fi
    local managed_dir installed
    managed_dir=$(uv python dir 2>/dev/null || true)
    installed=$(uv python list --only-installed 2>/dev/null || true)
    if [[ -n $managed_dir && $installed == *"$managed_dir"* ]]; then
        ws_output_status KEEP "uv managed Python already installed"
        return 0
    fi
    ws_runtime_uv_python || return 1
}
