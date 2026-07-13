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
    ((needs_repository)) || return 0
    ws_docker_repo_prepare "$platform" "$distro"
}

ws_docker_repair_macos_path() {
    local resources=${WORKSEED_APPLICATIONS_DIR:-/Applications}/Docker.app/Contents/Resources
    local sources destinations created=() index destination source
    sources=("$resources/bin/docker" "$resources/cli-plugins/docker-compose" "$resources/cli-plugins/docker-buildx")
    destinations=("$HOME/.local/bin/docker" "$HOME/.docker/cli-plugins/docker-compose" "$HOME/.docker/cli-plugins/docker-buildx")
    for source in "${sources[@]}"; do [[ -x $source ]] || return 1; done
    for index in "${!destinations[@]}"; do
        destination=${destinations[index]}
        source=${sources[index]}
        if [[ -L $destination && $(readlink "$destination") == "$source" ]]; then continue; fi
        [[ ! -e $destination && ! -L $destination ]] || return 1
    done
    mkdir -p "$HOME/.local/bin" "$HOME/.docker/cli-plugins" || return 1
    for index in "${!destinations[@]}"; do
        destination=${destinations[index]}
        source=${sources[index]}
        [[ -L $destination && $(readlink "$destination") == "$source" ]] && continue
        if ! ln -s "$source" "$destination"; then
            for destination in "${created[@]}"; do rm -f "$destination"; done
            return 1
        fi
        created+=("$destination")
    done
    PATH=$HOME/.local/bin:$PATH
    export PATH
}

ws_docker_apply() {
    local platform=$1 distro=$2 start_service=${3:-yes} state
    state=$(ws_docker_probe)
    if [[ $platform == macos && ($state == missing || $state == broken-cli || $state == missing-compose || $state == missing-buildx) && -d ${WORKSEED_APPLICATIONS_DIR:-/Applications}/Docker.app ]]; then
        ws_docker_repair_macos_path || return 1
        state=$(ws_docker_probe)
    fi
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
