#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/font_release.sh"

ws_fonts_apply() {
    local plan=$1 status tool _action source _sudo _note failed=0 name
    WORKSEED_FONT_RESULTS=''
    while IFS=$'\t' read -r status tool _action source _sudo _note; do
        [[ $status == install && $source == font:* ]] || continue
        name=${source#font:}
        if ws_font_release_install "$name"; then
            ws_output_status DONE "installed $tool"
            WORKSEED_FONT_RESULTS+="$tool"$'\t'"${WORKSEED_FONT_VERSION:-unknown}"$'\t'"${WORKSEED_FONT_SOURCE:-unknown}"$'\t'"${WORKSEED_FONT_SHA256:-unknown}"$'\n'
        else
            ws_output_status FAIL "failed to install $tool"
            failed=1
        fi
    done <<<"$plan"
    return "$failed"
}
