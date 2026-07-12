#!/usr/bin/env bash
ws_list_tools_run() {
    local profiles=base,shell,node,python,containers profile platform='' tool package
    while (($#)); do
        case "$1" in
            --profile)
                (($# >= 2)) || ws_error_usage "--profile requires a value"
                profiles=$2
                shift
                ;;
            --platform)
                (($# >= 2)) || ws_error_usage "--platform requires a value"
                case "$2" in
                    macos) platform=macos ;;
                    ubuntu | debian) platform=apt ;;
                    fedora | rhel) platform=dnf ;;
                    *) ws_error_usage "invalid platform: $2" ;;
                esac
                shift
                ;;
            *) ws_error_usage "unknown list-tools option: $1" ;;
        esac
        shift
    done
    ws_config_defaults
    while IFS= read -r tool; do
        profile=$(ws_manifest_field "$tool" profile)
        package=$(ws_manifest_field "$tool" "${platform:-command}")
        printf '%s\t%s\t%s\n' "$tool" "$profile" "$package"
    done < <(ws_manifest_profiles "$profiles")
}
