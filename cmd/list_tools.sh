#!/usr/bin/env bash
ws_list_tools_run() {
    local profiles profile platform='' os_id='' tool package preset='' profile_set=0 preset_set=0 resolved
    while (($#)); do
        case "$1" in
            --profile)
                (($# >= 2)) || ws_error_usage "--profile requires a value"
                profiles=$2
                profile_set=1
                shift
                ;;
            --preset)
                (($# >= 2)) || ws_error_usage "--preset requires a value"
                preset=$2
                preset_set=1
                shift
                ;;
            --platform)
                (($# >= 2)) || ws_error_usage "--platform requires a value"
                case "$2" in
                    macos) platform=macos ;;
                    ubuntu | debian) platform=apt ;;
                    fedora | rhel) platform=dnf ;;
                    tencentos) platform=dnf os_id=tencentos ;;
                    *) ws_error_usage "invalid platform: $2" ;;
                esac
                shift
                ;;
            *) ws_error_usage "unknown list-tools option: $1" ;;
        esac
        shift
    done
    ((profile_set == 0 || preset_set == 0)) || ws_error_usage "--profile and --preset cannot be combined"
    ws_config_defaults
    if ((preset_set)); then
        profiles=$(ws_manifest_preset "$preset") || ws_error_usage "unknown preset: $preset"
    elif ((profile_set == 0)); then
        profiles=$(ws_manifest_preset standard) || return 1
    fi
    resolved=$(ws_manifest_profiles "$profiles") || ws_error_usage "invalid profile or tool"
    while IFS= read -r tool; do
        profile=$(ws_manifest_field "$tool" profile)
        package=$(ws_manifest_source "$tool" "${platform:-command}" "$os_id")
        printf '%s\t%s\t%s\n' "$tool" "$profile" "$package"
    done <<<"$resolved"
}
