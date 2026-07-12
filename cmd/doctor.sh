#!/usr/bin/env bash
ws_doctor_run() {
    local json=0 checks name status detail first=1
    while (($#)); do
        case "$1" in --json) json=1 ;; *) ws_error_usage "unknown doctor option: $1" ;; esac
        shift
    done
    ws_platform_detect
    checks=$(ws_doctor_checks_collect)
    if ((json)); then
        printf '{"platform":"%s","distribution":"%s","architecture":"%s","checks":[' "$WORKSEED_PLATFORM" "$WORKSEED_DISTRO" "$WORKSEED_ARCH"
        while IFS=$'\t' read -r name status detail; do
            ((first)) || printf ','
            first=0
            printf '{"name":"%s","status":"%s","detail":"%s"}' "$(ws_output_json_escape "$name")" "$(ws_output_json_escape "$status")" "$(ws_output_json_escape "$detail")"
        done <<<"$checks"
        printf ']}\n'
    else
        while IFS=$'\t' read -r name status detail; do ws_output_status "$status" "$name: $detail"; done <<<"$checks"
    fi
}
