#!/usr/bin/env bash
ws_output_status() {
    local status=$1
    shift
    printf '%-7s %s\n' "${status^^}" "$*"
}

ws_output_json_escape() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    value=${value//$'\n'/\\n}
    printf '%s' "$value"
}
