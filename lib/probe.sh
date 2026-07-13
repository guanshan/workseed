#!/usr/bin/env bash
ws_probe_command() { command -v "$1" >/dev/null 2>&1; }
ws_probe_tool_state() {
    local name=$1 command candidate
    if [[ $name == nerd-font ]]; then
        ws_probe_nerd_font
        return
    fi
    if [[ $name == compose ]]; then
        docker compose version >/dev/null 2>&1 && printf 'healthy\n' || printf 'missing\n'
        return
    fi
    if [[ $name == buildx ]]; then
        docker buildx version >/dev/null 2>&1 && printf 'healthy\n' || printf 'missing\n'
        return
    fi
    if [[ $name == fd ]]; then
        [[ ",${WORKSEED_FORCE_MISSING:-}," != *",fd,"* ]] && command -v fd >/dev/null 2>&1 && candidate=fd
        [[ -n ${candidate:-} ]] || candidate=$(command -v fdfind 2>/dev/null || true)
    fi
    if [[ $name == bat ]]; then
        [[ ",${WORKSEED_FORCE_MISSING:-}," != *",bat,"* ]] && command -v bat >/dev/null 2>&1 && candidate=bat
        [[ -n ${candidate:-} ]] || candidate=$(command -v batcat 2>/dev/null || true)
    fi
    [[ ",${WORKSEED_FORCE_MISSING:-}," == *",$name,"* && -z ${candidate:-} ]] && {
        printf 'missing\n'
        return
    }
    command=$(ws_manifest_field "$name" command)
    [[ -n ${candidate:-} ]] || candidate=$(command -v "$command" 2>/dev/null || true)
    [[ -n $candidate ]] || {
        printf 'missing\n'
        return
    }
    if ws_probe_health "$name" "$candidate"; then printf 'healthy\n'; else printf 'broken\n'; fi
}

ws_probe_nerd_font() {
    local path
    [[ ",${WORKSEED_FORCE_MISSING:-}," == *",nerd-font,"* ]] && {
        printf 'missing\n'
        return
    }
    if command -v fc-list >/dev/null 2>&1 && fc-list : family 2>/dev/null | grep -i 'Nerd Font' >/dev/null; then
        printf 'healthy\n'
        return
    fi
    for path in \
        "$HOME/Library/Fonts/"*NerdFont*.ttf \
        "/Library/Fonts/"*NerdFont*.ttf \
        "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/"*NerdFont*.ttf \
        "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/workseed/"*/*NerdFont*.ttf \
        "$HOME/.fonts/"*NerdFont*.ttf; do
        if [[ -f $path ]]; then
            printf 'healthy\n'
            return
        fi
    done
    printf 'missing\n'
}

ws_probe_health() {
    local name=$1 command=$2
    case "$name" in
        docker-repo-tools) "$command" config-manager --help >/dev/null 2>&1 ;;
        yq) "$command" --version 2>/dev/null | grep -Eq 'mikefarah|version v?4\.' ;;
        openssl) "$command" version >/dev/null 2>&1 ;;
        tmux) "$command" -V >/dev/null 2>&1 ;;
        lsof | unzip | zip) "$command" -v >/dev/null 2>&1 ;;
        direnv) "$command" version >/dev/null 2>&1 ;;
        ca-certificates) [[ -r /etc/ssl/certs/ca-certificates.crt || -r /etc/pki/tls/certs/ca-bundle.crt || $WORKSEED_PLATFORM == macos ]] ;;
        *) "$command" --version >/dev/null 2>&1 ;;
    esac
}

ws_probe_tool() {
    [[ $(ws_probe_tool_state "$1") == healthy ]]
}

ws_probe_actual_command() {
    local name=$1 expected
    expected=$(ws_manifest_field "$name" command)
    [[ ",${WORKSEED_FORCE_MISSING:-}," != *",$name,"* ]] && command -v "$expected" >/dev/null 2>&1 && {
        printf '%s\n' "$expected"
        return
    }
    [[ $name == fd ]] && command -v fdfind >/dev/null 2>&1 && {
        printf 'fdfind\n'
        return
    }
    [[ $name == bat ]] && command -v batcat >/dev/null 2>&1 && {
        printf 'batcat\n'
        return
    }
    printf '%s\n' "$expected"
}

ws_probe_docker_state() {
    local info
    command -v docker >/dev/null 2>&1 || {
        printf 'missing\n'
        return
    }
    docker --version >/dev/null 2>&1 || {
        printf 'broken-cli\n'
        return
    }
    info=$(docker info 2>&1) && {
        printf 'healthy\n'
        return
    }
    if [[ ${info,,} == *permission* || ${info,,} == *denied* ]]; then
        printf 'socket-permission\n'
    elif [[ ${info,,} == *cannot\ connect* || ${info,,} == *daemon* ]]; then
        printf 'daemon-stopped\n'
    else
        printf 'daemon-unavailable\n'
    fi
}
