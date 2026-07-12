#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/diagnostics.sh"

ws_doctor_checks_emit() { printf '%s\t%s\t%s\n' "$1" "$2" "$3"; }

ws_doctor_checks_command() {
    local name=$1 command=$2
    if command -v "$command" >/dev/null 2>&1; then
        ws_doctor_checks_emit "$name" "done" "$("$command" --version 2>/dev/null | head -n1)"
    else
        ws_doctor_checks_emit "$name" warn "$command unavailable"
    fi
}

ws_doctor_checks_package() {
    local manager=none status="done" locked=no
    if command -v brew >/dev/null 2>&1; then
        manager=brew
    elif command -v apt-get >/dev/null 2>&1; then
        manager=apt
    elif command -v dnf >/dev/null 2>&1; then
        manager=dnf
    fi
    [[ $manager == none ]] && status=warn
    ws_doctor_checks_emit package-manager "$status" "$manager"
    if [[ $manager == apt ]] && command -v fuser >/dev/null 2>&1; then
        fuser /var/lib/dpkg/lock-frontend /var/lib/apt/lists/lock >/dev/null 2>&1 && locked=yes
    elif [[ $manager == dnf ]] && pgrep -x dnf >/dev/null 2>&1; then
        locked=yes
    fi
    [[ $locked == yes ]] && status=warn || status="done"
    ws_doctor_checks_emit package-lock "$status" "$locked"
}

ws_doctor_checks_shell() {
    local status="done" rc count detail
    ws_doctor_checks_emit shell "done" "current=${SHELL:-unknown}; engine=Bash ${BASH_VERSION}"
    [[ ":$PATH:" == *":$HOME/.local/bin:"* ]] || status=warn
    [[ $status == "done" ]] && detail='local bin present' || detail='local bin missing'
    ws_doctor_checks_emit path "$status" "$detail"
    status="done"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [[ -e $rc ]] || continue
        count=$(grep -c '^# >>> workseed >>>$' "$rc" || true)
        ((count <= 1)) || status=warn
    done
    [[ $status == "done" ]] && detail='no duplicate markers' || detail='duplicate markers found'
    ws_doctor_checks_emit rc "$status" "$detail"
}

ws_doctor_checks_runtimes() {
    ws_doctor_checks_command fnm fnm
    ws_doctor_checks_command node node
    ws_doctor_checks_command npm npm
    ws_doctor_checks_command corepack corepack
    ws_doctor_checks_command pnpm pnpm
    ws_doctor_checks_command uv uv
    local managed=warn detail='no uv managed Python detected'
    if command -v uv >/dev/null 2>&1; then
        detail=$(uv python list --only-installed 2>/dev/null | head -n1)
        [[ -n $detail ]] && managed="done"
    fi
    ws_doctor_checks_emit python "$managed" "$detail"
}

ws_doctor_checks_collect() {
    local status detail available docker_state lock_dir
    ws_platform_supported && status="done" || status=warn
    ws_doctor_checks_emit platform "$status" "$WORKSEED_PLATFORM/$WORKSEED_DISTRO/$WORKSEED_VERSION_ID/$WORKSEED_ARCH"
    IFS=$'\t' read -r status detail < <(ws_diagnostics_network)
    ws_doctor_checks_emit network "$status" "$detail"
    available=$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2{print $4}')
    [[ ${available:-0} -ge 1048576 ]] && status="done" || status=warn
    ws_doctor_checks_emit disk "$status" "${available:-unknown} KiB available"
    command -v sudo >/dev/null 2>&1 || [[ $EUID -eq 0 ]] && status="done" || status=warn
    ws_doctor_checks_emit sudo "$status" "$([[ $EUID -eq 0 ]] && echo 'running as root' || echo 'sudo availability checked')"
    ws_doctor_checks_package
    ws_doctor_checks_shell
    ws_doctor_checks_runtimes
    docker_state=$(ws_docker_probe)
    [[ $docker_state == healthy ]] && status="done" || status=warn
    ws_doctor_checks_emit docker "$status" "$docker_state"
    [[ $(ws_probe_tool_state compose) == healthy ]] && status="done" || status=warn
    [[ $status == "done" ]] && detail=present || detail=missing
    ws_doctor_checks_emit docker-compose "$status" "$detail"
    [[ $(ws_probe_tool_state buildx) == healthy ]] && status="done" || status=warn
    [[ $status == "done" ]] && detail=present || detail=missing
    ws_doctor_checks_emit docker-buildx "$status" "$detail"
    lock_dir=${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/workseed-${UID}
    [[ -d $lock_dir ]] && status=warn || status="done"
    ws_doctor_checks_emit lock "$status" "$([[ -d $lock_dir ]] && echo 'apply or restore lock present' || echo 'no active mutation lock')"
}
