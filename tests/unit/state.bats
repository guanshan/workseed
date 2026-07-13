#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_STATE_HOME="$HOME/state"
    mkdir -p "$HOME/a"
    export WORKSEED_ROOT="$REPO_ROOT"
    source "$REPO_ROOT/lib/state.sh"
    ws_state_run_create
}

@test "backup keys cannot collide for similar paths" {
    printf one >"$HOME/a/b"
    printf two >"$HOME/a_b"
    ws_state_backup "$HOME/a/b"
    ws_state_backup "$HOME/a_b"
    run find "$WORKSEED_RUN_DIR/backups" -type f
    [ "$status" -eq 0 ]
    [ "$(printf '%s\n' "$output" | wc -l)" -eq 2 ]
}

@test "run record contains only scoped plan result backup and checksum files" {
    printf secret >"$HOME/file"
    ws_state_backup "$HOME/file"
    ws_state_record_after "$HOME/file"
    find "$WORKSEED_RUN_DIR" -type f -print | while read -r file; do
        case "$file" in "$WORKSEED_RUN_DIR/plan.tsv" | "$WORKSEED_RUN_DIR/result.tsv" | "$WORKSEED_RUN_DIR/checksums.tsv" | "$WORKSEED_RUN_DIR/backups/"*) ;; *) return 1 ;; esac
    done
}

@test "new run always creates fixed record structure" {
    [ -d "$WORKSEED_RUN_DIR/backups" ]
    [ -f "$WORKSEED_RUN_DIR/plan.tsv" ]
    [ -f "$WORKSEED_RUN_DIR/result.tsv" ]
    [ -f "$WORKSEED_RUN_DIR/checksums.tsv" ]
}

@test "failed after-checksum recording can restore the before image" {
    printf before >"$HOME/file"
    ws_state_backup "$HOME/file"
    printf after >"$HOME/file"

    ws_state_rollback "$HOME/file"

    [ "$(cat "$HOME/file")" = before ]
}

@test "rollback copy failure preserves the current file" {
    printf before >"$HOME/file"
    ws_state_backup "$HOME/file"
    printf after >"$HOME/file"
    cp() { return 73; }
    export -f cp

    run ws_state_rollback "$HOME/file"

    [ "$status" -eq 1 ]
    [ "$(cat "$HOME/file")" = after ]
}

@test "apply result records scoped steps and final summary" {
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    export WORKSEED_SKIP_PREREQUISITES=1
    mkdir -p "$XDG_RUNTIME_DIR"
    env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile personal --yes >/dev/null
    latest=$(find "$XDG_STATE_HOME/workseed/runs" -mindepth 1 -maxdepth 1 -type d | sort | tail -n1)
    grep -q $'^done\tvim-config' "$latest/result.tsv"
    grep -q $'^done\tgit-config' "$latest/result.tsv"
    grep -q $'^done\tapply' "$latest/result.tsv"
}

@test "apply stops before configuration when run state cannot be created" {
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    export XDG_STATE_HOME=/proc/workseed-state-test
    export XDG_CONFIG_HOME="$HOME/config"
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    export WORKSEED_SKIP_PREREQUISITES=1
    mkdir -p "$XDG_RUNTIME_DIR"

    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes

    [ "$status" -eq 1 ]
    [[ "$output" == *'cannot create run state'* ]]
    [ ! -e "$XDG_CONFIG_HOME/workseed/shell/common.sh" ]
}
