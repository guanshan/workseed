#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/lib/probe.sh"
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/docker_repo.sh"
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/system.sh"
ws_docker_probe() {
    local state
    state=$(ws_probe_docker_state)
    [[ $state != healthy ]] && {
        printf '%s\n' "$state"
        return
    }
    docker compose version >/dev/null 2>&1 || {
        printf 'missing-compose\n'
        return
    }
    docker buildx version >/dev/null 2>&1 || {
        printf 'missing-buildx\n'
        return
    }
    printf 'healthy\n'
}

ws_docker_prepare() {
    local platform=$1 distro=$2 state needs_repository=0
    state=$(ws_docker_probe)
    [[ $state == missing || $state == missing-compose || $state == missing-buildx ]] && needs_repository=1
    if [[ $platform == linux && $state != missing ]]; then
        docker compose version >/dev/null 2>&1 || needs_repository=1
        docker buildx version >/dev/null 2>&1 || needs_repository=1
    fi
    ((needs_repository)) || return 0
    ws_docker_repo_prepare "$platform" "$distro"
}

ws_docker_apply() {
    local platform=$1 distro=$2 start_service=${3:-yes} state
    state=$(ws_docker_probe)
    case "$state" in
        healthy) ws_output_status KEEP "Docker CLI, Compose, and daemon are healthy" ;;
        daemon-stopped)
            ws_output_status WARN "Docker daemon is not running"
            if [[ $platform == linux && $start_service == yes ]]; then ws_system_start_docker || return 1; fi
            ;;
        socket-permission) ws_output_status WARN "Docker socket permission denied; review docker group root-equivalent risk" ;;
        missing-compose | missing-buildx)
            ws_output_status FAIL "Docker Compose or Buildx is missing"
            return 1
            ;;
        missing)
            ws_output_status FAIL "Docker installation did not provide a CLI"
            return 1
            ;;
        *) ws_output_status WARN "Docker is present but unavailable: $state" ;;
    esac
}
