#!/usr/bin/env bash
ws_plan_docker_action() {
    local source=$1 state
    state=$(ws_probe_docker_state)
    if [[ $WORKSEED_PLATFORM == macos && $state == missing && -d ${WORKSEED_APPLICATIONS_DIR:-/Applications}/Docker.app ]]; then
        printf 'warn\trepair-path\tapplication\n'
    elif [[ $state == healthy ]]; then
        printf 'keep\tpreserve\t%s\n' "$source"
    elif [[ $state == daemon-stopped || $state == socket-permission || $state == daemon-unavailable ]]; then
        printf 'warn\tpreserve\t%s\n' "$source"
    else
        printf 'install\tinstall\t%s\n' "$source"
    fi
}

ws_plan_tool_action() {
    local tool=$1 source=$2 command=$3 status action probe_state
    if [[ $tool == build-toolchain && $source == xcode-clt ]]; then
        if xcode-select -p >/dev/null 2>&1; then
            status=keep
            action=preserve
        else
            status=blocked
            action='xcode-select --install'
        fi
    elif [[ $tool == docker ]]; then
        IFS=$'\t' read -r status action source < <(ws_plan_docker_action "$source")
    elif
        probe_state=$(ws_probe_tool_state "$tool")
        [[ $probe_state == healthy ]]
    then
        status=keep
        action=preserve
        command=$(ws_probe_actual_command "$tool")
    elif [[ $probe_state == broken ]]; then
        status=warn
        action=inspect
    elif [[ $source == diagnostic ]]; then
        status=skip
        action=report-only
    elif [[ $source == component:desktop && $WORKSEED_PLATFORM == macos && -d ${WORKSEED_APPLICATIONS_DIR:-/Applications}/Docker.app ]]; then
        status=warn
        action=repair-path
    elif [[ $source == - ]]; then
        status=skip
        action=unsupported
    else
        status=install
        action=install
    fi
    printf '%s\t%s\t%s\t%s\n' "$status" "$action" "$source" "$command"
}

ws_plan_generate() {
    local profiles=$1 tool command status action source platform_field resolved needs_sudo note tag
    resolved=$(ws_manifest_profiles "$profiles") || return 1
    [[ -n $resolved ]] || return 0
    ws_manifest_dependencies_valid "$resolved" || return 1
    if [[ $WORKSEED_PLATFORM == macos ]]; then
        platform_field=macos
    elif [[ $WORKSEED_DISTRO == fedora || $WORKSEED_DISTRO == rhel ]]; then
        platform_field=dnf
    else
        platform_field=apt
    fi
    while IFS= read -r tool; do
        command=$(ws_manifest_field "$tool" command)
        source=$(ws_manifest_source "$tool" "$platform_field" "${WORKSEED_OS_ID:-}")
        IFS=$'\t' read -r status action source command < <(ws_plan_tool_action "$tool" "$source" "$command")
        needs_sudo=no
        [[ $status == install && $source != - && $source != binary:* && $source != font:* && $source != runtime:* && $source != bundled:* && $source != diagnostic && $platform_field != macos ]] && needs_sudo=yes
        note="command=$command"
        if [[ $source == binary:* ]]; then
            tag=$(ws_manifest_binary_tag "$tool" "$WORKSEED_PLATFORM" "$WORKSEED_ARCH")
            note+=";version=$tag"
        elif [[ $source == font:* ]]; then
            tag=$(ws_manifest_font_tag "${source#font:}")
            note+=";version=$tag"
        fi
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$status" "$tool" "$action" "$source" "$needs_sudo" "$note"
    done <<<"$resolved"
}
