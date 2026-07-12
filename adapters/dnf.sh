#!/usr/bin/env bash
ws_dnf_privileged() {
    if [[ ${WORKSEED_TEST_EUID:-$EUID} -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
ws_dnf_is_installed() { rpm -q "$1" >/dev/null 2>&1; }
ws_dnf_install() {
    local -a packages=("$@") missing=() package
    for package in "${packages[@]}"; do ws_dnf_is_installed "$package" || missing+=("$package"); done
    ((${#missing[@]})) || return 0
    ws_output_status WARN "sudo dnf install ${missing[*]}"
    ws_dnf_privileged dnf install -y "${missing[@]}"
}
