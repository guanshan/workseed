#!/usr/bin/env bash
ws_apply_result() { printf '%s\t%s\t%s\n' "$1" "$2" "${3:-}" >>"$WORKSEED_RUN_DIR/result.tsv"; }
ws_apply_mark_failure() {
    ws_output_status FAIL "$1"
    ws_apply_result fail step "$1"
    WORKSEED_APPLY_FAILURES=1
}

ws_apply_config_steps() {
    local profiles=$1
    if [[ $profiles == *shell* || $profiles == *interactive* ]]; then
        if ws_shell_config_apply "$profiles"; then ws_apply_result "done" shell-config; else ws_apply_mark_failure "shell configuration conflict"; fi
    fi
    if ws_vim_config_apply; then ws_apply_result "done" vim-config; else ws_apply_mark_failure "vim configuration failed"; fi
    if ws_git_config_apply "$WORKSEED_CONFIG_GIT_DELTA" "$WORKSEED_ARG_YES"; then ws_apply_result "done" git-config; else ws_apply_mark_failure "Git configuration failed"; fi
}

ws_apply_runtime_steps() {
    local profiles=$1
    if [[ $profiles == *node* ]]; then
        if ws_node_apply "$WORKSEED_CONFIG_PNPM_INSTALL_METHOD" "$WORKSEED_PLATFORM" "$WORKSEED_ARCH"; then
            ws_apply_result "done" node "$(node --version 2>/dev/null)"
            ws_apply_result "done" npm "$(npm --version 2>/dev/null)"
            ws_apply_result "done" pnpm "$(pnpm --version 2>/dev/null)"
        else
            ws_apply_mark_failure "Node.js setup failed"
        fi
    fi
    if [[ $profiles == *python* ]]; then
        if ws_python_apply; then ws_apply_result "done" uv "$(uv --version 2>/dev/null)"; else ws_apply_mark_failure "Python setup failed"; fi
    fi
}

ws_apply_system_steps() {
    local profiles=$1 adapter binary_failed=0
    if [[ $WORKSEED_PLATFORM == macos ]]; then
        adapter=brew
    elif [[ $WORKSEED_DISTRO == fedora || $WORKSEED_DISTRO == rhel ]]; then
        adapter=dnf
    else
        adapter=apt
    fi
    if [[ $profiles == *containers* ]]; then ws_docker_prepare "$WORKSEED_PLATFORM" "$WORKSEED_DISTRO" || ws_apply_mark_failure "Docker repository setup failed"; fi
    if ws_system_packages_apply "$adapter" "$WORKSEED_PLAN"; then ws_apply_result "done" system-packages "$adapter"; else ws_apply_mark_failure "system package installation failed"; fi
    local font_tool font_version font_source font_sha
    if ws_fonts_apply "$WORKSEED_PLAN"; then
        while IFS=$'\t' read -r font_tool font_version font_source font_sha; do
            [[ -n $font_tool ]] && ws_apply_result "done" "font:$font_tool" "$font_version $font_source sha256:$font_sha"
        done <<<"${WORKSEED_FONT_RESULTS:-}"
    else
        ws_apply_mark_failure "font installation failed"
    fi
    ws_binaries_apply "$WORKSEED_PLATFORM" "$WORKSEED_ARCH" "$WORKSEED_PLAN" || binary_failed=1
    local binary_tool binary_version binary_source binary_sha
    while IFS=$'\t' read -r binary_tool binary_version binary_source binary_sha; do
        [[ -n $binary_tool ]] && ws_apply_result "done" "binary:$binary_tool" "$binary_version $binary_source sha256:$binary_sha"
    done <<<"${WORKSEED_BINARY_RESULTS:-}"
    if ((binary_failed)); then
        ws_apply_result fail binaries
        WORKSEED_APPLY_FAILURES=1
    else ws_apply_result "done" binaries; fi
    ws_compat_apply
    ws_apply_config_steps "$profiles"
    ws_apply_runtime_steps "$profiles"
    if [[ $profiles == *containers* ]]; then
        if ws_docker_apply "$WORKSEED_PLATFORM" "$WORKSEED_DISTRO" "$WORKSEED_CONFIG_DOCKER_START_SERVICE"; then ws_apply_result "done" docker "$(ws_docker_probe)"; else ws_apply_mark_failure "Docker validation failed"; fi
    fi
    if [[ $profiles == *extras* ]]; then ws_extras_apply "$WORKSEED_PLATFORM" "$WORKSEED_ARCH" "$WORKSEED_PLAN" || ws_apply_mark_failure "extras setup failed"; fi
}

ws_apply_run() {
    ws_plan_cmd_parse apply "$@"
    ws_plan_cmd_prepare || return $?
    printf 'STATUS\tTARGET\tACTION\tSOURCE\tSUDO\tNOTE\n%s\n' "$WORKSEED_PLAN"
    ((WORKSEED_PLAN_BLOCKED == 0)) || return 3
    if ((!WORKSEED_ARG_YES)); then
        [[ -t 0 ]] || ws_error_usage "apply requires --yes in non-interactive mode"
        read -r -p 'Apply this plan? [y/N] ' answer
        [[ $answer == y || $answer == Y ]] || return 0
    fi
    ws_lock_acquire || {
        ws_output_status FAIL "another apply or restore is running"
        return 1
    }
    trap ws_lock_release EXIT
    ws_state_run_create || {
        ws_output_status FAIL "cannot create run state"
        return 1
    }
    printf '%s\n' "$WORKSEED_PLAN" >"$WORKSEED_RUN_DIR/plan.tsv" || {
        ws_output_status FAIL "cannot record plan"
        return 1
    }
    local profiles=$WORKSEED_RESOLVED_PROFILES
    WORKSEED_APPLY_FAILURES=0
    if [[ ${WORKSEED_TEST_MODE:-0} == 1 ]]; then ws_apply_config_steps "$profiles"; else ws_apply_system_steps "$profiles"; fi
    if ((WORKSEED_APPLY_FAILURES)); then
        ws_apply_result fail apply
        ws_output_status FAIL "run=$WORKSEED_RUN_ID completed with failures"
        return 1
    fi
    ws_apply_result "done" apply
    ws_output_status DONE "run=$WORKSEED_RUN_ID"
}
