#!/usr/bin/env bash
ws_apt_privileged() {
    if [[ ${WORKSEED_TEST_EUID:-$EUID} -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
ws_apt_is_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
ws_apt_install() {
    local -a packages=("$@") missing=() package
    for package in "${packages[@]}"; do ws_apt_is_installed "$package" || missing+=("$package"); done
    ((${#missing[@]})) || return 0
    ws_output_status WARN "sudo apt-get install ${missing[*]}"
    ws_apt_privileged apt-get update && ws_apt_privileged apt-get install -y --no-install-recommends "${missing[@]}"
}
