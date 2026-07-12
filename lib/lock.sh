#!/usr/bin/env bash
ws_lock_acquire() {
    local root=${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/workseed-${UID}
    local pid=''
    if [[ -f $root/pid ]]; then read -r pid <"$root/pid" || true; fi
    if [[ $pid =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then return 1; fi
    rm -rf "$root"
    if command -v flock >/dev/null 2>&1; then
        exec {WORKSEED_LOCK_FD}>"${root}.lock"
        flock -n "$WORKSEED_LOCK_FD" || return 1
    fi
    mkdir "$root" || return 1
    printf '%s\n' "$$" >"$root/pid"
    WORKSEED_LOCK_DIR=$root
}
ws_lock_release() {
    [[ -n ${WORKSEED_LOCK_DIR:-} ]] && rm -rf "$WORKSEED_LOCK_DIR"
    if [[ -n ${WORKSEED_LOCK_FD:-} ]]; then
        flock -u "$WORKSEED_LOCK_FD"
        exec {WORKSEED_LOCK_FD}>&-
    fi
}
