#!/usr/bin/env bash
# shellcheck disable=SC2034 # Configuration globals are consumed by sourced modules.
ws_config_defaults() {
    WORKSEED_CONFIG_PRESET=standard
    WORKSEED_CONFIG_PROFILES=
    WORKSEED_CONFIG_PRESET_SET=0
    WORKSEED_CONFIG_PROFILES_SET=0
    WORKSEED_CONFIG_NODE_CHANNEL=lts
    WORKSEED_CONFIG_PNPM_INSTALL_METHOD=auto
    WORKSEED_CONFIG_PYTHON_REQUEST=stable
    WORKSEED_CONFIG_DOCKER_BACKEND=auto
    WORKSEED_CONFIG_DOCKER_START_SERVICE=yes
    WORKSEED_CONFIG_DOCKER_GROUP=never
    WORKSEED_CONFIG_DEFAULT_SHELL=keep
    WORKSEED_CONFIG_GIT_DELTA=prompt
    WORKSEED_CONFIG_VIMRC_MODE=skip
    WORKSEED_CONFIG_VIMRC_SOURCE=
    WORKSEED_CONFIG_EXTRA_TOOLS=
    WORKSEED_CONFIG_EXCLUDED_TOOLS=
}

ws_config_validate_value() {
    local key=$1 value=$2 allowed=
    case "$key" in
        PROFILES | EXTRA_TOOLS | EXCLUDED_TOOLS) return 0 ;;
        PRESET) allowed='basic standard full' ;;
        NODE_CHANNEL) allowed='lts' ;;
        PNPM_INSTALL_METHOD) allowed='auto standalone npm' ;;
        PYTHON_REQUEST) allowed='stable' ;;
        DOCKER_BACKEND) allowed='auto' ;;
        DOCKER_START_SERVICE) allowed='yes no' ;;
        DOCKER_GROUP) allowed='never' ;;
        DEFAULT_SHELL) allowed='keep' ;;
        GIT_DELTA) allowed='prompt enable disable' ;;
        VIMRC_MODE) allowed='copy symlink skip' ;;
        VIMRC_SOURCE) return 0 ;;
        *) return 1 ;;
    esac
    [[ " $allowed " == *" $value "* ]]
}

ws_config_load() {
    local path=${1:-} line key value expanded seen=' '
    ws_config_defaults
    [[ -n $path ]] || path=${XDG_CONFIG_HOME:-$HOME/.config}/workseed/config.conf
    [[ -f $path ]] || return 0
    while IFS= read -r line || [[ -n $line ]]; do
        [[ -z $line || $line == \#* ]] && continue
        [[ $line == *=* ]] || return 1
        key=${line%%=*}
        value=${line#*=}
        [[ $key =~ ^[A-Z_]+$ ]] || return 1
        [[ $seen != *" $key "* ]] || return 1
        seen+="$key "
        # shellcheck disable=SC2016 # These are literal unsafe syntax markers.
        [[ $value != *'$('* && $value != *'`'* && $value != *'${'* && $value != *';'* ]] || return 1
        if [[ $value == *'$'* ]]; then
            # shellcheck disable=SC2016 # Match the only allowed literal variable.
            [[ $value == '$HOME' || $value == '$HOME/'* ]] || return 1
            expanded=$HOME${value#\$HOME}
            value=$expanded
        fi
        ws_config_validate_value "$key" "$value" || return 1
        printf -v "WORKSEED_CONFIG_$key" '%s' "$value"
        case "$key" in
            PRESET) WORKSEED_CONFIG_PRESET_SET=1 ;;
            PROFILES) WORKSEED_CONFIG_PROFILES_SET=1 ;;
        esac
    done <"$path"
    ((WORKSEED_CONFIG_PRESET_SET == 0 || WORKSEED_CONFIG_PROFILES_SET == 0)) || return 1
    ((WORKSEED_CONFIG_PROFILES_SET == 0)) || [[ -n $WORKSEED_CONFIG_PROFILES ]]
}
