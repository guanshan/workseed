#!/usr/bin/env bash
ws_error_usage() {
    ws_output_status FAIL "$*" >&2
    exit 2
}

ws_error_blocked() {
    ws_output_status BLOCKED "$*" >&2
    return 3
}
