#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/steps/docker.sh"
}

@test "healthy docker performs no mutation" {
    ws_docker_probe() { printf 'healthy\n'; }
    ws_docker_repo_prepare() { printf 'repo-called'; }
    ws_system_start_docker() { printf 'start-called'; }
    export -f ws_docker_probe ws_docker_repo_prepare ws_system_start_docker
    run ws_docker_apply linux ubuntu yes
    [ "$status" -eq 0 ]
    [[ "$output" == *KEEP* ]]
    [[ "$output" != *called* ]]
}

@test "stopped daemon is warned and not reinstalled" {
    ws_docker_probe() { printf 'daemon-stopped\n'; }
    ws_docker_repo_prepare() { printf 'repo-called'; }
    docker() { return 1; }
    export -f ws_docker_probe ws_docker_repo_prepare docker
    run ws_docker_prepare linux ubuntu
    [ "$status" -eq 0 ]
    [[ "$output" != *called* ]]
}

@test "missing docker prepares supported linux repository" {
    ws_docker_probe() { printf 'missing\n'; }
    ws_docker_repo_prepare() { printf '%s:%s' "$1" "$2"; }
    export -f ws_docker_probe ws_docker_repo_prepare
    run ws_docker_prepare linux debian
    [ "$status" -eq 0 ]
    [ "$output" = 'linux:debian' ]
}

@test "missing compose prepares plugin repository without engine reinstall" {
    ws_docker_probe() { printf 'missing-compose\n'; }
    ws_docker_repo_prepare() { printf '%s:%s' "$1" "$2"; }
    export -f ws_docker_probe ws_docker_repo_prepare
    run ws_docker_prepare linux ubuntu
    [ "$status" -eq 0 ]
    [ "$output" = 'linux:ubuntu' ]
}

@test "rhel missing docker prepares verified official repository" {
    ws_docker_probe() { printf 'missing\n'; }
    ws_docker_repo_prepare() { printf '%s:%s' "$1" "$2"; }
    export -f ws_docker_probe ws_docker_repo_prepare
    run ws_docker_prepare linux rhel
    [ "$status" -eq 0 ]
    [ "$output" = 'linux:rhel' ]
}

@test "macOS Docker Desktop repair installs CLI and plugin links" {
    export HOME="$BATS_TEST_TMPDIR/home"
    export WORKSEED_APPLICATIONS_DIR="$BATS_TEST_TMPDIR/Applications"
    resources="$WORKSEED_APPLICATIONS_DIR/Docker.app/Contents/Resources"
    mkdir -p "$resources/bin" "$resources/cli-plugins" "$HOME" "$BATS_TEST_TMPDIR/broken-path"
    printf '#!/bin/sh\nexit 1\n' >"$BATS_TEST_TMPDIR/broken-path/docker"
    chmod +x "$BATS_TEST_TMPDIR/broken-path/docker"
    export PATH="$BATS_TEST_TMPDIR/broken-path:$PATH"
    cat >"$resources/bin/docker" <<'SH'
#!/bin/sh
case "$*" in
  --version) exit 0 ;;
  info) exit 0 ;;
  'compose version') "$HOME/.docker/cli-plugins/docker-compose" ;;
  'buildx version') "$HOME/.docker/cli-plugins/docker-buildx" ;;
esac
SH
    printf '#!/bin/sh\nexit 0\n' >"$resources/cli-plugins/docker-compose"
    printf '#!/bin/sh\nexit 0\n' >"$resources/cli-plugins/docker-buildx"
    chmod +x "$resources/bin/docker" "$resources/cli-plugins/"*

    run ws_docker_apply macos macos yes

    [ "$status" -eq 0 ]
    [ -L "$HOME/.local/bin/docker" ]
    [ -L "$HOME/.docker/cli-plugins/docker-compose" ]
    [ -L "$HOME/.docker/cli-plugins/docker-buildx" ]
}

@test "macOS Docker Desktop repair preserves unmanaged destinations" {
    export HOME="$BATS_TEST_TMPDIR/unmanaged-home"
    export WORKSEED_APPLICATIONS_DIR="$BATS_TEST_TMPDIR/unmanaged-applications"
    resources="$WORKSEED_APPLICATIONS_DIR/Docker.app/Contents/Resources"
    mkdir -p "$resources/bin" "$resources/cli-plugins" "$HOME/.local/bin"
    for path in "$resources/bin/docker" "$resources/cli-plugins/docker-compose" "$resources/cli-plugins/docker-buildx"; do
        printf '#!/bin/sh\nexit 0\n' >"$path"
        chmod +x "$path"
    done
    printf unmanaged >"$HOME/.local/bin/docker"

    run ws_docker_repair_macos_path

    [ "$status" -eq 1 ]
    [ "$(cat "$HOME/.local/bin/docker")" = unmanaged ]
    [ ! -e "$HOME/.docker/cli-plugins/docker-compose" ]
}

@test "macOS Docker Desktop repair rolls back newly created links" {
    export HOME="$BATS_TEST_TMPDIR/rollback-home"
    export WORKSEED_APPLICATIONS_DIR="$BATS_TEST_TMPDIR/rollback-applications"
    resources="$WORKSEED_APPLICATIONS_DIR/Docker.app/Contents/Resources"
    mkdir -p "$resources/bin" "$resources/cli-plugins" "$HOME"
    for path in "$resources/bin/docker" "$resources/cli-plugins/docker-compose" "$resources/cli-plugins/docker-buildx"; do
        printf '#!/bin/sh\nexit 0\n' >"$path"
        chmod +x "$path"
    done
    ln() {
        [[ ${3:-} == *docker-buildx ]] && return 75
        command ln "$@"
    }
    export -f ln

    run ws_docker_repair_macos_path

    [ "$status" -eq 1 ]
    [ ! -e "$HOME/.local/bin/docker" ]
    [ ! -e "$HOME/.docker/cli-plugins/docker-compose" ]
    [ ! -e "$HOME/.docker/cli-plugins/docker-buildx" ]
}
