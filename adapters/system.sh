#!/usr/bin/env bash
ws_system_privileged() {
    if [[ ${WORKSEED_TEST_EUID:-$EUID} -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
ws_system_start_docker() {
    ws_output_status WARN "sudo systemctl enable --now docker"
    ws_system_privileged systemctl enable --now docker
}
