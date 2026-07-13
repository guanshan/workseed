#!/usr/bin/env bash
ws_lock_write_pid() { printf '%s\n' "$$" >"$1/pid"; }

ws_lock_claim_directory() {
    local root=$1 pid stale _attempt
    for _attempt in 1 2 3; do
        if mkdir "$root" 2>/dev/null; then
            if ! ws_lock_write_pid "$root"; then
                rm -rf "$root"
                return 1
            fi
            WORKSEED_LOCK_DIR=$root
            return 0
        fi
        pid=''
        if [[ -f $root/pid ]]; then read -r pid <"$root/pid" || true; fi
        [[ $pid =~ ^[0-9]+$ ]] || return 1
        kill -0 "$pid" 2>/dev/null && return 1
        stale=${root}.stale.$$.$RANDOM
        if mv "$root" "$stale" 2>/dev/null; then rm -rf "$stale"; fi
    done
    return 1
}

ws_lock_acquire() {
    local root=${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/workseed-${UID}
    if command -v flock >/dev/null 2>&1; then
        exec {WORKSEED_LOCK_FD}>"${root}.lock"
        if ! flock -n "$WORKSEED_LOCK_FD"; then
            exec {WORKSEED_LOCK_FD}>&-
            unset WORKSEED_LOCK_FD
            return 1
        fi
    fi
    if ! ws_lock_claim_directory "$root"; then
        if [[ -n ${WORKSEED_LOCK_FD:-} ]]; then
            flock -u "$WORKSEED_LOCK_FD"
            exec {WORKSEED_LOCK_FD}>&-
            unset WORKSEED_LOCK_FD
        fi
        return 1
    fi
}

ws_lock_release() {
    local pid=''
    if [[ -n ${WORKSEED_LOCK_DIR:-} && -f $WORKSEED_LOCK_DIR/pid ]]; then read -r pid <"$WORKSEED_LOCK_DIR/pid" || true; fi
    [[ $pid == "$$" ]] && rm -rf "$WORKSEED_LOCK_DIR"
    if [[ -n ${WORKSEED_LOCK_FD:-} ]]; then
        flock -u "$WORKSEED_LOCK_FD"
        exec {WORKSEED_LOCK_FD}>&-
    fi
}
