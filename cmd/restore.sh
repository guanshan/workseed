#!/usr/bin/env bash
ws_restore_replace() {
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

ws_restore_run() {
    ws_plan_cmd_parse restore "$@"
    local run_dir=${WORKSEED_ARG_RUN:-} target backup before after current failed=0
    if ((WORKSEED_ARG_RUN_SET)); then
        [[ -n $WORKSEED_ARG_RUN ]] || ws_error_usage "--run requires a non-empty value"
    fi
    if [[ -n $run_dir ]]; then
        [[ $run_dir =~ ^[0-9]{8}T[0-9]{6}Z-[0-9]+$ ]] || ws_error_usage "invalid run id"
        run_dir=$(ws_state_root)/runs/$run_dir
    fi
    [[ -n $run_dir ]] || run_dir=$(ws_state_latest_run) || {
        ws_output_status WARN "no restorable configuration found"
        return 0
    }
    [[ -f $run_dir/checksums.tsv ]] || ws_error_usage "run record not found or not restorable"
    while IFS=$'\t' read -r target backup before after; do ws_output_status WARN "restore $target to checksum=$before"; done <"$run_dir/checksums.tsv"
    if ((!WORKSEED_ARG_YES)); then
        [[ -t 0 ]] || ws_error_usage "restore requires --yes in non-interactive mode"
        read -r -p 'Restore these files? [y/N] ' answer
        [[ $answer == y || $answer == Y ]] || return 0
    fi
    ws_lock_acquire || {
        ws_output_status FAIL "another apply or restore is running"
        return 1
    }
    trap ws_lock_release EXIT
    while IFS=$'\t' read -r target backup before after; do
        if [[ -e $target || -L $target ]]; then current=$(ws_state_checksum "$target"); else current=absent; fi
        if [[ $current != "$after" ]]; then
            ws_output_status FAIL "$target changed since apply"
            failed=1
            continue
        fi
        if [[ $before == absent ]]; then
            rm -f "$target" || {
                ws_output_status FAIL "failed to remove $target"
                failed=1
                continue
            }
        else
            ws_restore_replace "$backup" "$target" || {
                ws_output_status FAIL "failed to restore $target"
                failed=1
                continue
            }
        fi
        ws_output_status DONE "restored $target"
    done <"$run_dir/checksums.tsv"
    ((failed == 0))
}
