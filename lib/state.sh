#!/usr/bin/env bash
ws_state_root() { printf '%s/workseed\n' "${XDG_STATE_HOME:-$HOME/.local/state}"; }
ws_state_run_create() {
    WORKSEED_RUN_ID=$(date -u +%Y%m%dT%H%M%SZ)-$$
    WORKSEED_RUN_DIR=$(ws_state_root)/runs/$WORKSEED_RUN_ID
    mkdir -p "$WORKSEED_RUN_DIR/backups" || return 1
    : >"$WORKSEED_RUN_DIR/plan.tsv" || return 1
    : >"$WORKSEED_RUN_DIR/result.tsv" || return 1
    : >"$WORKSEED_RUN_DIR/checksums.tsv" || return 1
    export WORKSEED_RUN_ID WORKSEED_RUN_DIR
}

ws_state_checksum() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi
}

ws_state_path_key() {
    if command -v sha256sum >/dev/null 2>&1; then
        printf '%s' "$1" | sha256sum | awk '{print $1}'
    else
        printf '%s' "$1" | shasum -a 256 | awk '{print $1}'
    fi
}

ws_state_backup() {
    local target=$1 key backup before
    key=$(ws_state_path_key "$target")
    backup=$WORKSEED_RUN_DIR/backups/$key
    if [[ -e $target || -L $target ]]; then
        cp -a "$target" "$backup" || return 1
        before=$(ws_state_checksum "$target") || return 1
    else
        before=absent
        : >"$backup.absent" || return 1
    fi
    printf '%s\t%s\t%s\t\n' "$target" "$backup" "$before" >>"$WORKSEED_RUN_DIR/checksums.tsv" || return 1
}

ws_state_record_after() {
    local target=$1 after tmp
    after=$(ws_state_checksum "$target") || return 1
    tmp=$WORKSEED_RUN_DIR/checksums.tsv.tmp
    awk -F '\t' -v OFS='\t' -v t="$target" -v a="$after" '$1==t{$4=a}1' "$WORKSEED_RUN_DIR/checksums.tsv" >"$tmp" || return 1
    mv "$tmp" "$WORKSEED_RUN_DIR/checksums.tsv" || return 1
}

ws_state_replace() {
    local backup=$1 target=$2 temporary
    temporary=$(mktemp "$(dirname "$target")/.workseed-restore.XXXXXX") || return 1
    rm -f "$temporary" || return 1
    cp -a "$backup" "$temporary" || {
        rm -f "$temporary"
        return 1
    }
    mv -f "$temporary" "$target" || {
        rm -f "$temporary"
        return 1
    }
}

ws_state_rollback() {
    local target=$1 backup before _after
    IFS=$'\t' read -r _target backup before _after < <(awk -F '\t' -v t="$target" '$1==t{line=$0} END{print line}' "$WORKSEED_RUN_DIR/checksums.tsv")
    [[ -n ${backup:-} ]] || return 1
    if [[ $before == absent ]]; then rm -f "$target"; else ws_state_replace "$backup" "$target"; fi
}

ws_state_latest_run() {
    local root
    root=$(ws_state_root)/runs
    [[ -d $root ]] || return 1
    find "$root" -mindepth 1 -maxdepth 1 -type d | sort | tail -n 1
}
