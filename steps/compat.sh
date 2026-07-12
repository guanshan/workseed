#!/usr/bin/env bash
ws_compat_link() {
    local desired=$1 actual=$2 source target
    target=$HOME/.local/bin/$desired
    if [[ ",${WORKSEED_FORCE_MISSING:-}," != *",$desired,"* ]] && command -v "$desired" >/dev/null 2>&1; then return 0; fi
    source=$(command -v "$actual" 2>/dev/null) || return 0
    mkdir -p "$HOME/.local/bin"
    if [[ -e $target && ! -L $target ]]; then
        ws_output_status WARN "$target exists and is not managed; preserved"
        return 0
    fi
    if [[ -L $target ]]; then
        case "$(readlink "$target")" in */fdfind | */batcat) ;; *)
            ws_output_status WARN "$target symlink is not managed; preserved"
            return 0
            ;;
        esac
    fi
    ln -sfn "$source" "$target"
}

ws_compat_apply() {
    ws_compat_link fd fdfind
    ws_compat_link bat batcat
}
