#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    source "$REPO_ROOT/adapters/docker_repo.sh"
}

@test "docker repository codename parser does not leak os-release variables" {
    fixture="$BATS_TEST_TMPDIR/os-release"
    printf 'NAME="Example Linux"\nVERSION_CODENAME="stable"\n' >"$fixture"
    NAME=sentinel

    run ws_docker_repo_codename "$fixture"

    [ "$status" -eq 0 ]
    [ "$output" = stable ]
    [ "$NAME" = sentinel ]
}

@test "missing Docker repository codename returns failure without exiting the engine" {
    fixture="$BATS_TEST_TMPDIR/os-release"
    printf 'NAME="Example Linux"\n' >"$fixture"

    run ws_docker_repo_codename "$fixture"

    [ "$status" -eq 1 ]
    [ -z "$output" ]
}

@test "TencentOS uses configured distribution repositories" {
    export WORKSEED_OS_ID=tencentos
    ws_docker_repo_dnf() { printf 'external-repository-called\n'; }
    export -f ws_docker_repo_dnf

    run ws_docker_repo_prepare linux rhel

    [ "$status" -eq 0 ]
    [ -z "$output" ]
}
