#!/usr/bin/env bash
# shellcheck disable=SC2034 # Argument globals are consumed by apply/restore modules.
ws_plan_cmd_parse() {
    local mode=$1
    shift
    WORKSEED_ARG_PROFILE='' WORKSEED_ARG_PRESET='' WORKSEED_ARG_CONFIG='' WORKSEED_ARG_JSON=0 WORKSEED_ARG_YES=0 WORKSEED_ARG_RUN=''
    WORKSEED_ARG_PROFILE_SET=0 WORKSEED_ARG_PRESET_SET=0 WORKSEED_ARG_CONFIG_SET=0 WORKSEED_ARG_RUN_SET=0
    while (($#)); do
        case "$1" in
            --profile | --preset | --config | --run)
                (($# >= 2)) || ws_error_usage "$1 requires a value"
                case "$mode:$1" in plan:--profile | plan:--preset | plan:--config | apply:--profile | apply:--preset | apply:--config | restore:--run) ;; *) ws_error_usage "$1 is not valid for $mode" ;; esac
                printf -v "WORKSEED_ARG_${1#--}" '%s' "$2" 2>/dev/null || true
                case "$1" in --profile) WORKSEED_ARG_PROFILE=$2 ;; --preset) WORKSEED_ARG_PRESET=$2 ;; --config) WORKSEED_ARG_CONFIG=$2 ;; --run) WORKSEED_ARG_RUN=$2 ;; esac
                case "$1" in --profile) WORKSEED_ARG_PROFILE_SET=1 ;; --preset) WORKSEED_ARG_PRESET_SET=1 ;; --config) WORKSEED_ARG_CONFIG_SET=1 ;; --run) WORKSEED_ARG_RUN_SET=1 ;; esac
                shift
                ;;
            --json)
                [[ $mode == plan ]] || ws_error_usage "--json is not valid for $mode"
                WORKSEED_ARG_JSON=1
                ;;
            --yes)
                [[ $mode == apply || $mode == restore ]] || ws_error_usage "--yes is not valid for $mode"
                WORKSEED_ARG_YES=1
                ;;
            *) ws_error_usage "unknown option: $1" ;;
        esac
        shift
    done
}

ws_plan_cmd_prepare() {
    if ((WORKSEED_ARG_CONFIG_SET)); then
        [[ -n $WORKSEED_ARG_CONFIG && -f $WORKSEED_ARG_CONFIG ]] || ws_error_usage "configuration file not found"
    fi
    if ((WORKSEED_ARG_PROFILE_SET)); then
        [[ -n $WORKSEED_ARG_PROFILE ]] || ws_error_usage "--profile requires a non-empty value"
    fi
    if ((WORKSEED_ARG_PRESET_SET)); then
        [[ -n $WORKSEED_ARG_PRESET ]] || ws_error_usage "--preset requires a non-empty value"
    fi
    ((WORKSEED_ARG_PROFILE_SET == 0 || WORKSEED_ARG_PRESET_SET == 0)) || ws_error_usage "--profile and --preset cannot be combined"
    ws_config_load "$WORKSEED_ARG_CONFIG" || ws_error_usage "invalid configuration"
    ws_platform_detect
    if [[ $WORKSEED_PLATFORM == unknown || $WORKSEED_ARCH == unknown || ($WORKSEED_PLATFORM == linux && $WORKSEED_DISTRO == unknown) ]] || ! ws_platform_supported; then
        ws_error_blocked "unsupported or unidentified platform"
        return 3
    fi
    local profiles
    if ((WORKSEED_ARG_PROFILE_SET)); then
        profiles=$WORKSEED_ARG_PROFILE
    elif ((WORKSEED_ARG_PRESET_SET)); then
        profiles=$(ws_manifest_preset "$WORKSEED_ARG_PRESET") || ws_error_usage "unknown preset: $WORKSEED_ARG_PRESET"
    elif [[ -n $WORKSEED_CONFIG_PROFILES ]]; then
        profiles=$WORKSEED_CONFIG_PROFILES
    else
        profiles=$(ws_manifest_preset "$WORKSEED_CONFIG_PRESET") || ws_error_usage "unknown preset: $WORKSEED_CONFIG_PRESET"
    fi
    WORKSEED_RESOLVED_PROFILES=$profiles
    WORKSEED_PLAN=$(ws_plan_generate "$profiles") || ws_error_usage "invalid profile or tool"
    if [[ $profiles == *shell* || $profiles == *interactive* ]]; then ws_plan_cmd_append "$(ws_shell_config_plan "$profiles")"; fi
    ws_plan_cmd_append "$(ws_vim_config_plan)"
    ws_plan_cmd_append "$(ws_git_config_plan)"
    WORKSEED_PLAN_BLOCKED=0
    grep -q '^blocked' <<<"$WORKSEED_PLAN" && WORKSEED_PLAN_BLOCKED=1
    if [[ ${WORKSEED_SKIP_PREREQUISITES:-0} != 1 ]]; then
        local reason
        if ! reason=$(ws_prerequisites_check "$WORKSEED_PLAN"); then
            ws_plan_cmd_append "blocked"$'\t'"prerequisites"$'\t'"refuse"$'\t'"-"$'\t'"no"$'\t'"BLOCKED $reason"
            WORKSEED_PLAN_BLOCKED=1
        fi
    fi
}

ws_plan_cmd_append() {
    local row=$1
    [[ -n $row ]] || return 0
    if [[ -n $WORKSEED_PLAN ]]; then WORKSEED_PLAN+=$'\n'; fi
    WORKSEED_PLAN+=$row
}

ws_plan_cmd_json() {
    local first=1 status tool action source sudo _note line decoded
    printf '{"actions":['
    while IFS= read -r line; do
        [[ -n $line ]] || continue
        decoded=${line//$'\t'/$'\x1f'}
        IFS=$'\x1f' read -r status tool action source sudo _note <<<"$decoded"
        ((first)) || printf ','
        first=0
        printf '{"status":"%s","target":"%s","action":"%s","source":"%s","sudo":%s}' \
            "$(ws_output_json_escape "$status")" "$(ws_output_json_escape "$tool")" "$(ws_output_json_escape "$action")" "$(ws_output_json_escape "$source")" \
            "$([[ $sudo == yes ]] && echo true || echo false)"
    done <<<"$WORKSEED_PLAN"
    printf ']}\n'
}

ws_plan_cmd_run() {
    ws_plan_cmd_parse plan "$@"
    ws_plan_cmd_prepare || return $?
    if ((WORKSEED_ARG_JSON)); then
        ws_plan_cmd_json
    else
        printf 'STATUS\tTARGET\tACTION\tSOURCE\tSUDO\tNOTE\n'
        printf '%s\n' "$WORKSEED_PLAN"
    fi
    ((WORKSEED_PLAN_BLOCKED == 0)) || return 3
}
