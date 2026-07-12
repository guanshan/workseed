#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/binary_release.sh"

ws_binaries_apply() {
    local platform=$1 arch=$2 plan=$3 status tool _action source _sudo _note failed=0
    WORKSEED_BINARY_RESULTS=''
    while IFS=$'\t' read -r status tool _action source _sudo _note; do
        [[ $status == install && $source == binary:* ]] || continue
        [[ $tool == bun ]] && continue
        if ws_binary_release_install "$tool" "$platform" "$arch"; then
            ws_output_status DONE "installed $tool"
            WORKSEED_BINARY_RESULTS+="$tool"$'\t'"${WORKSEED_BINARY_VERSION:-unknown}"$'\t'"${WORKSEED_BINARY_SOURCE:-unknown}"$'\t'"${WORKSEED_BINARY_SHA256:-unknown}"$'\n'
        else
            ws_output_status FAIL "failed to install $tool"
            failed=1
        fi
    done <<<"$plan"
    return "$failed"
}
