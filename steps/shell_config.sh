#!/usr/bin/env bash
ws_shell_config_block() {
    cat <<'EOF'
# >>> workseed >>>
if [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/common.sh" ]; then
    . "${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/common.sh"
fi
# <<< workseed <<<
EOF
}

ws_shell_config_update_rc() {
    local target=$1 count tmp
    count=$(grep -c '^# >>> workseed >>>$' "$target" 2>/dev/null || true)
    ((count <= 1)) || return 1
    tmp=$(mktemp "${target}.workseed.XXXXXX") || return 1
    if [[ -e $target ]]; then
        awk '/^# >>> workseed >>>$/{skip=1;next}/^# <<< workseed <<<$/{skip=0;next}!skip{print}' "$target" >"$tmp" || {
            rm -f "$tmp"
            return 1
        }
    else
        : >"$tmp" || return 1
    fi
    if [[ -s $tmp ]] && ! printf '\n' >>"$tmp"; then
        rm -f "$tmp"
        return 1
    fi
    ws_shell_config_block >>"$tmp" || {
        rm -f "$tmp"
        return 1
    }
    if cmp -s "$tmp" "$target"; then
        rm -f "$tmp"
        return 0
    fi
    ws_state_backup "$target" || {
        rm -f "$tmp"
        return 1
    }
    mv "$tmp" "$target" || return 1
    ws_state_record_after "$target" || {
        ws_state_rollback "$target"
        return 1
    }
}

ws_shell_config_install_file() {
    local source=$1 target=$2 temporary
    [[ -f $target ]] && cmp -s "$source" "$target" && return 0
    temporary=$(mktemp "${target}.workseed.XXXXXX") || return 1
    cp "$source" "$temporary" || {
        rm -f "$temporary"
        return 1
    }
    ws_state_backup "$target" || {
        rm -f "$temporary"
        return 1
    }
    mv "$temporary" "$target" || return 1
    ws_state_record_after "$target" || {
        ws_state_rollback "$target"
        return 1
    }
}

ws_shell_config_plan() {
    local profiles=${1:-} config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell name target status rc count names='common bash zsh'
    [[ $profiles == *interactive* ]] && names+=' interactive'
    for name in $names; do
        target=$config_dir/$name.sh
        [[ -f $target ]] && cmp -s "$WORKSEED_ROOT/templates/shell/$name.sh" "$target" && status=keep || status=configure
        printf '%s\t%s\t%s\ttemplate\tno\tmanaged shell file\n' "$status" "$target" "$([[ $status == keep ]] && echo preserve || echo write)"
    done
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [[ -e $rc ]] || continue
        count=$(grep -c '^# >>> workseed >>>$' "$rc" || true)
        # shellcheck disable=SC2016 # Marker intentionally contains a literal fallback expression.
        if ((count > 1)); then
            status=blocked
        elif ((count == 1)) && grep -Fq '${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/common.sh' "$rc"; then
            status=keep
        else
            status=configure
        fi
        printf '%s\t%s\t%s\tmarker-block\tno\tShell startup file\n' "$status" "$rc" "$([[ $status == keep ]] && echo preserve || echo update)"
    done
    # shellcheck disable=SC2016 # Match literal $HOME text in a startup file.
    if [[ -f $HOME/.bash_profile ]] && ! grep -Eq '(^|[[:space:].])((~|\$HOME)/)?\.bashrc' "$HOME/.bash_profile"; then
        printf 'warn\t%s\tmanual\tlogin-shell\tno\tsource .bashrc manually\n' "$HOME/.bash_profile"
    fi
}

ws_shell_config_apply() {
    local profiles=${1:-} config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell names='common bash zsh'
    mkdir -p "$config_dir"
    local name temporary
    [[ $profiles == *interactive* ]] && names+=' interactive'
    for name in $names; do ws_shell_config_install_file "$WORKSEED_ROOT/templates/shell/$name.sh" "$config_dir/$name.sh" || return 1; done
    if command -v fzf >/dev/null 2>&1; then
        for name in bash zsh; do
            temporary=$(mktemp)
            fzf --"$name" >"$temporary" 2>/dev/null || : >"$temporary"
            ws_shell_config_install_file "$temporary" "$config_dir/completions.$name" || {
                rm -f "$temporary"
                return 1
            }
            rm -f "$temporary"
        done
    fi
    if [[ -e $HOME/.bashrc || ${SHELL:-} == */bash ]]; then ws_shell_config_update_rc "$HOME/.bashrc" || return 1; fi
    if [[ -e $HOME/.zshrc || ${SHELL:-} == */zsh ]]; then ws_shell_config_update_rc "$HOME/.zshrc" || return 1; fi
}
