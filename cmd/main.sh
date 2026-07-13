#!/usr/bin/env bash
set -o pipefail
WORKSEED_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
readonly WORKSEED_ROOT
for file in output error platform config manifest probe plan state lock; do
    # shellcheck source=/dev/null
    source "$WORKSEED_ROOT/lib/$file.sh"
done
for file in system_packages fonts binaries compat shell_config vim_config git_config node python docker extras doctor_checks prerequisites; do
    # shellcheck source=/dev/null
    source "$WORKSEED_ROOT/steps/$file.sh"
done
for file in doctor plan apply restore list_tools; do
    # shellcheck source=/dev/null
    source "$WORKSEED_ROOT/cmd/$file.sh"
done

ws_main_help() {
    cat <<'EOF'
Usage: workseed <doctor|plan|apply|restore|list-tools|version|help> [options]

  workseed doctor [--json]
  workseed plan [--preset <name> | --profile <names>] [--config <path>] [--json]
  workseed apply [--preset <name> | --profile <names>] [--config <path>] [--yes]
  workseed restore [--run <id>] [--yes]
  workseed list-tools [--preset <name> | --profile <names>] [--platform <name>]
EOF
}

ws_main_dispatch() {
    local command=${1:-help}
    shift || true
    case "$command" in
        doctor) ws_doctor_run "$@" ;;
        plan) ws_plan_cmd_run "$@" ;;
        apply) ws_apply_run "$@" ;;
        restore) ws_restore_run "$@" ;;
        list-tools) ws_list_tools_run "$@" ;;
        version)
            [[ $# -eq 0 ]] || ws_error_usage "version takes no arguments"
            cat "$WORKSEED_ROOT/VERSION"
            ;;
        help | -h | --help) ws_main_help ;;
        *) ws_error_usage "unknown command: $command" ;;
    esac
}

ws_main_dispatch "$@"
