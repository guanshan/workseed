#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_STATE_HOME="$HOME/.local/state"
    mkdir -p "$HOME" "$BATS_TEST_TMPDIR/mock"
    export PATH="$BATS_TEST_TMPDIR/mock:$PATH"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/lib/state.sh"
    source "$REPO_ROOT/steps/git_config.sh"
    ws_state_run_create
}

@test "delta prompt skips in yes mode" {
    run ws_git_config_apply prompt 1
    [ "$status" -eq 0 ]
    [[ "$output" == *WARN* ]]
    [ ! -e "$HOME/.gitconfig" ]
}

@test "delta enable preserves an existing pager" {
    printf '[core]\n\tpager = less\n' >"$HOME/.gitconfig"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/delta"
    chmod +x "$BATS_TEST_TMPDIR/mock/delta"
    run ws_git_config_apply enable 1
    [ "$status" -eq 0 ]
    [[ "$output" == *KEEP* ]]
    grep -q 'pager = less' "$HOME/.gitconfig"
}

@test "delta enable sets pager and records backup" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/delta"
    printf '#!/bin/sh\nif [ "$1 $2 $3" = "config --global --get" ]; then exit 1; fi\nif [ "$1 $2 $4" = "config --file core.pager" ]; then printf "[core]\\n\\tpager = delta\\n" >"$3"; fi\n' >"$BATS_TEST_TMPDIR/mock/git"
    chmod +x "$BATS_TEST_TMPDIR/mock/delta" "$BATS_TEST_TMPDIR/mock/git"
    run ws_git_config_apply enable 1
    [ "$status" -eq 0 ]
    grep -q 'pager = delta' "$HOME/.gitconfig"
    [ -s "$WORKSEED_RUN_DIR/checksums.tsv" ]
}

@test "delta enable leaves Git config unchanged when a substep fails" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/delta"
    cat >"$BATS_TEST_TMPDIR/mock/git" <<'SH'
#!/bin/sh
if [ "$1 $2 $3" = "config --global --get" ]; then exit 1; fi
if [ "$1 $2 $4" = "config --file interactive.diffFilter" ]; then exit 73; fi
exit 0
SH
    chmod +x "$BATS_TEST_TMPDIR/mock/delta" "$BATS_TEST_TMPDIR/mock/git"

    run ws_git_config_apply enable 1

    [ "$status" -eq 1 ]
    [ ! -e "$HOME/.gitconfig" ]
    [ ! -s "$WORKSEED_RUN_DIR/checksums.tsv" ]
}
