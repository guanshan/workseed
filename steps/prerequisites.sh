#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/diagnostics.sh"

ws_prerequisites_check() {
    local plan=$1 network_status network_detail available
    grep -q '^install' <<<"$plan" || return 0
    IFS=$'\t' read -r network_status network_detail < <(ws_diagnostics_network)
    [[ $network_status == "done" ]] || {
        printf 'network: %s\n' "$network_detail"
        return 1
    }
    available=$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2{print $4}')
    [[ ${available:-0} -ge 1048576 ]] || {
        printf 'disk: at least 1 GiB free is required\n'
        return 1
    }
    if [[ $EUID -ne 0 ]] && grep -q $'\tyes\t' <<<"$plan" && ! command -v sudo >/dev/null 2>&1; then
        printf 'sudo: command unavailable\n'
        return 1
    fi
    if [[ $WORKSEED_PLATFORM == macos ]] || grep -q $'\tyes\t' <<<"$plan"; then
        case "$WORKSEED_DISTRO" in
            macos) command -v brew >/dev/null 2>&1 || {
                printf 'package-manager: Homebrew unavailable\n'
                return 1
            } ;;
            ubuntu | debian) command -v apt-get >/dev/null 2>&1 || {
                printf 'package-manager: APT unavailable\n'
                return 1
            } ;;
            fedora | rhel) command -v dnf >/dev/null 2>&1 || {
                printf 'package-manager: DNF unavailable\n'
                return 1
            } ;;
        esac
    fi
}
