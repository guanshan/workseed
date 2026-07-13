#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export WORKSEED_TEST_UNAME_S=Linux
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    mkdir -p "$HOME"
}

@test "offline installation plan is blocked and rendered" {
    run env WORKSEED_SKIP_PREREQUISITES=0 WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 3 ]
    [[ "$output" == *BLOCKED*network* ]]
}

@test "offline apply refuses before creating state" {
    export XDG_STATE_HOME="$HOME/state"
    run env WORKSEED_SKIP_PREREQUISITES=0 WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 3 ]
    [ ! -d "$XDG_STATE_HOME/workseed/runs" ]
}

@test "plan containing only keep actions does not require network" {
    mkdir "$BATS_TEST_TMPDIR/mock"
    for command in git curl wget openssl gpg lsof rsync vim cc unzip zip tar; do
        printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/$command"
        chmod +x "$BATS_TEST_TMPDIR/mock/$command"
    done
    run env PATH="$BATS_TEST_TMPDIR/mock:$PATH" WORKSEED_SKIP_PREREQUISITES=0 WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" plan --profile base
    [ "$status" -eq 0 ]
}
