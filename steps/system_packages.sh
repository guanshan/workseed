#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/apt.sh"
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/dnf.sh"
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/brew.sh"

ws_system_packages_apply() {
    local adapter=$1 plan=$2 status _tool _action package _sudo _note part
    local -a packages=()
    while IFS=$'\t' read -r status _tool _action package _sudo _note; do
        [[ $status == install && $package != - && $package != binary:* && $package != font:* && $package != runtime:* && $package != bundled:* && $package != diagnostic ]] || continue
        while IFS= read -r part; do
            [[ -n $part ]] || continue
            [[ " ${packages[*]} " == *" $part "* ]] || packages+=("$part")
        done < <(tr ',' '\n' <<<"$package")
    done <<<"$plan"
    ((${#packages[@]})) || return 0
    case "$adapter" in
        apt) ws_apt_install "${packages[@]}" ;;
        dnf) ws_dnf_install "${packages[@]}" ;;
        brew) ws_brew_install "${packages[@]}" ;;
        *) return 1 ;;
    esac || return 1
}
