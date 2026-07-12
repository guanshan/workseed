#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    mkdir -p "$HOME/.local/bin" "$BATS_TEST_TMPDIR/mock"
    export PATH="$BATS_TEST_TMPDIR/mock:$HOME/.local/bin:/usr/bin:/bin"
    export WORKSEED_FORCE_MISSING=fd,bat
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/steps/compat.sh"
}

@test "creates user fd link for fdfind" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/fdfind"
    chmod +x "$BATS_TEST_TMPDIR/mock/fdfind"
    run ws_compat_apply
    [ "$status" -eq 0 ]
    [ -L "$HOME/.local/bin/fd" ]
    [ "$(readlink "$HOME/.local/bin/fd")" = "$BATS_TEST_TMPDIR/mock/fdfind" ]
}

@test "never overwrites an existing user fd file" {
    printf 'mine\n' >"$HOME/.local/bin/fd"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/fdfind"
    chmod +x "$BATS_TEST_TMPDIR/mock/fdfind"
    run ws_compat_apply
    [ "$status" -eq 0 ]
    [ "$(cat "$HOME/.local/bin/fd")" = mine ]
    [[ "$output" == *WARN* ]]
}

@test "creates user bat link for batcat" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/batcat"
    chmod +x "$BATS_TEST_TMPDIR/mock/batcat"
    run ws_compat_apply
    [ "$status" -eq 0 ]
    [ "$(readlink "$HOME/.local/bin/bat")" = "$BATS_TEST_TMPDIR/mock/batcat" ]
}
