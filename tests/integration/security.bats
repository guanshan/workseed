#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_STATE_HOME="$HOME/state"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    export WORKSEED_SKIP_PREREQUISITES=1
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
}

@test "layer check fails closed when ripgrep is unavailable" {
    run env PATH=/nonexistent /bin/bash "$REPO_ROOT/scripts/dev/check-layers.sh"
    [ "$status" -eq 1 ]
    [ "$output" = "ripgrep required" ]
}

@test "source has no forbidden privileged language installs" {
    run rg -n 'sudo[[:space:]]+(npm|pip3?)([[:space:]]|$)|--break-system-packages|(curl|wget).*\|[[:space:]]*(sudo[[:space:]]+)?(sh|bash)([[:space:]]|$)' "$REPO_ROOT" --glob '*.sh' --glob '!tests/**'
    [ "$status" -eq 1 ]
}

@test "source never changes login shell or docker group membership" {
    run rg -n '\b(chsh|usermod|gpasswd)[[:space:]]' "$REPO_ROOT" --glob '*.sh' --glob '!tests/**'
    [ "$status" -eq 1 ]
}

@test "environment secrets are absent from run records" {
    run env PRIVATE_TOKEN=workseed-secret-value WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile personal --yes
    [ "$status" -eq 0 ]
    run rg -n 'workseed-secret-value' "$XDG_STATE_HOME/workseed"
    [ "$status" -eq 1 ]
}

@test "build toolchain package names occur only in manifest data" {
    run rg -n 'build-essential|pkgconf-pkg-config|gcc-c\+\+' "$REPO_ROOT" --glob '!manifests/tools.tsv' --glob '!docs/**' --glob '!tests/**'
    [ "$status" -eq 1 ]
}
