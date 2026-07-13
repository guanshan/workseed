#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CONFIG_HOME="$HOME/.config"
    export XDG_STATE_HOME="$HOME/.state"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    export WORKSEED_SKIP_PREREQUISITES=1
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
    touch "$HOME/.bashrc"
}

@test "shell plan lists generated files and rc modification" {
    run "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *'shell/common.sh'* ]]
    [[ "$output" == *'.bashrc'* ]]
    [[ "$output" == *$'configure\t'* ]]
}

@test "shell plan keeps files after apply" {
    env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes >/dev/null
    run "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *$'keep\t'*'shell/common.sh'* ]]
    [[ "$output" == *$'keep\t'*'.bashrc'* ]]
}

@test "vim and delta configuration appear in plan" {
    printf 'vim\n' >"$HOME/source.vim"
    printf 'PROFILES=personal\nVIMRC_MODE=copy\nVIMRC_SOURCE=$HOME/source.vim\nGIT_DELTA=enable\n' >"$HOME/config.conf"
    run "$REPO_ROOT/workseed" plan --config "$HOME/config.conf"
    [ "$status" -eq 0 ]
    [[ "$output" == *'.vimrc'* ]]
    [[ "$output" == *'git/core.pager'* ]]
}

@test "bash login profile without bashrc load is warned" {
    printf 'export LOGIN_ONLY=yes\n' >"$HOME/.bash_profile"
    run "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *$'warn\t'*'.bash_profile'*'source .bashrc manually'* ]]
}

@test "empty personal profile emits only complete configuration rows" {
    run "$REPO_ROOT/workseed" plan --profile personal
    [ "$status" -eq 0 ]
    [[ "$output" != *$'install\t\tinstall'* ]]
    printf '%s\n' "$output" | tail -n +2 | awk -F '\t' 'NF != 6 || $1 == "" || $2 == "" || $3 == "" || $4 == "" || $5 == "" || $6 == "" {exit 1}'
}

@test "personal JSON preserves empty-profile configuration fields" {
    run "$REPO_ROOT/workseed" plan --profile personal --json
    [ "$status" -eq 0 ]
    printf '%s' "$output" | python3 -c '
import json, sys
actions = json.load(sys.stdin)["actions"]
assert len(actions) == 2
vim = actions[0]
assert vim["status"] == "skip"
assert vim["target"].endswith("/.vimrc")
assert vim["action"] == "preserve"
assert vim["source"] == "-"
assert vim["sudo"] is False
'
}

@test "explicit missing config and empty profile fail closed" {
    run "$REPO_ROOT/workseed" plan --config "$HOME/missing.conf"
    [ "$status" -eq 2 ]
    [[ "$output" == *'configuration file not found'* ]]

    run "$REPO_ROOT/workseed" plan --profile ''
    [ "$status" -eq 2 ]
    [[ "$output" == *'non-empty value'* ]]
}

@test "explicit empty restore run does not select latest run" {
    run "$REPO_ROOT/workseed" restore --run '' --yes
    [ "$status" -eq 2 ]
    [[ "$output" == *'non-empty value'* ]]
}
