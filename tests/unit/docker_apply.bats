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
