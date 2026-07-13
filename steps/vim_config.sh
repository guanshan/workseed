#!/usr/bin/env bash
ws_vim_config_plan() {
    local mode=${WORKSEED_CONFIG_VIMRC_MODE:-skip} source=${WORKSEED_CONFIG_VIMRC_SOURCE:-} target=$HOME/.vimrc status action display_source
    if [[ $mode == skip ]]; then
        status=skip
        action=preserve
    elif [[ ! -r $source || $source == "$target" ]]; then
        status=blocked
        action=refuse
    elif [[ $mode == copy && -f $target ]] && cmp -s "$source" "$target"; then
        status=keep
        action=preserve
    elif [[ $mode == symlink && -L $target && $(readlink "$target") == "$source" ]]; then
        status=keep
        action=preserve
    else
        status=configure
        action=$mode
    fi
    display_source=${source:--}
    printf '%s\t%s\t%s\t%s\tno\tVim configuration\n' "$status" "$target" "$action" "$display_source"
}

ws_vim_config_apply() {
    local mode=${WORKSEED_CONFIG_VIMRC_MODE:-skip} source=${WORKSEED_CONFIG_VIMRC_SOURCE:-} target=$HOME/.vimrc
    [[ $mode == skip ]] && return 0
    [[ -r $source && $source != "$target" ]] || return 1
    [[ $mode == copy && -f $target ]] && cmp -s "$source" "$target" && return 0
    [[ $mode == symlink && -L $target && $(readlink "$target") == "$source" ]] && return 0
    ws_state_backup "$target" || return 1
    case "$mode" in
        copy) cp "$source" "$target" ;;
        symlink) ln -sfn "$source" "$target" ;;
        *) return 1 ;;
    esac || {
        ws_state_rollback "$target"
        return 1
    }
    ws_state_record_after "$target" || {
        ws_state_rollback "$target"
        return 1
    }
}
