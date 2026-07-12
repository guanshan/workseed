#!/usr/bin/env bash
ws_diagnostics_network() {
    if [[ ${WORKSEED_DIAGNOSTICS_OFFLINE:-0} == 1 ]]; then
        printf 'warn\toffline test mode\n'
        return 0
    fi
    if command -v curl >/dev/null 2>&1 && curl -fsSI --connect-timeout 3 --max-time 5 https://github.com >/dev/null 2>&1; then
        printf 'done\tDNS and HTTPS succeeded\n'
    elif command -v wget >/dev/null 2>&1 && wget --https-only --spider --timeout=5 https://github.com >/dev/null 2>&1; then
        printf 'done\tDNS and HTTPS succeeded\n'
    else
        printf 'warn\tDNS or HTTPS check failed\n'
    fi
}
