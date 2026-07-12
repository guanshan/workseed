#!/usr/bin/env bash
ws_git_config_plan() {
    local mode=${WORKSEED_CONFIG_GIT_DELTA:-prompt} pager filter status action
    pager=$(git config --global --get core.pager 2>/dev/null || true)
    filter=$(git config --global --get interactive.diffFilter 2>/dev/null || true)
    if [[ $mode == disable ]]; then
        status=skip
        action=preserve
    elif [[ -n $pager || -n $filter ]]; then
        status=keep
        action=preserve
    elif [[ $mode == prompt ]]; then
        status=warn
        action=prompt
    else
        status=configure
        action=enable
    fi
    printf '%s\tgit/core.pager\t%s\tdelta\tno\tGit pager configuration\n' "$status" "$action"
}

ws_git_config_apply() {
    local mode=${1:-prompt} noninteractive=${2:-0} target=$HOME/.gitconfig pager filter
    [[ $mode == disable ]] && return 0
    if [[ $mode == prompt ]]; then
        if ((noninteractive)) || [[ ! -t 0 || -n ${CI:-} ]]; then
            ws_output_status WARN "GIT_DELTA=prompt skipped in non-interactive mode"
            return 0
        fi
        read -r -p 'Enable delta as the Git pager? [y/N] ' answer
        [[ $answer == y || $answer == Y ]] || return 0
    fi
    command -v delta >/dev/null 2>&1 || {
        ws_output_status WARN "delta is unavailable; Git config unchanged"
        return 0
    }
    pager=$(git config --global --get core.pager 2>/dev/null || true)
    filter=$(git config --global --get interactive.diffFilter 2>/dev/null || true)
    if [[ -n $pager || -n $filter ]]; then
        ws_output_status KEEP "existing Git pager configuration preserved"
        return 0
    fi
    ws_state_backup "$target"
    git config --global core.pager delta || return 1
    git config --global interactive.diffFilter 'delta --color-only' || return 1
    git config --global delta.navigate true || return 1
    ws_state_record_after "$target"
}
