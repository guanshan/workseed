#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CONFIG_HOME="$HOME/custom-config"
    export XDG_STATE_HOME="$HOME/state"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
    touch "$HOME/.bashrc"
}

@test "managed aliases preserve aliases defined earlier" {
    run bash -c "shopt -s expand_aliases; alias ll='custom'; source '$REPO_ROOT/templates/shell/common.sh'; alias ll"
    [ "$status" -eq 0 ]
    [[ "$output" == *"alias ll='custom'"* ]]
}

@test "rc block generation failure preserves the original file" {
    export WORKSEED_ROOT="$REPO_ROOT"
    source "$REPO_ROOT/lib/state.sh"
    source "$REPO_ROOT/steps/shell_config.sh"
    ws_state_run_create
    printf 'original\n' >"$HOME/.bashrc"
    ws_shell_config_block() {
        printf 'partial-block\n'
        return 73
    }
    export -f ws_shell_config_block

    run ws_shell_config_update_rc "$HOME/.bashrc"

    [ "$status" -eq 1 ]
    [ "$(cat "$HOME/.bashrc")" = original ]
    [ ! -s "$WORKSEED_RUN_DIR/checksums.tsv" ]
}

@test "rc block honors XDG_CONFIG_HOME" {
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    grep -F '${XDG_CONFIG_HOME:-$HOME/.config}/workseed/shell/common.sh' "$HOME/.bashrc"
}

@test "common shell loads bash and zsh specific files" {
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    grep -F 'bash.sh' "$XDG_CONFIG_HOME/workseed/shell/common.sh"
    grep -F 'zsh.sh' "$XDG_CONFIG_HOME/workseed/shell/common.sh"
}

@test "shell setup pre-generates available fzf completion" {
    mkdir "$BATS_TEST_TMPDIR/mock"
    printf '#!/bin/sh\nprintf "# generated completion\\n"\n' >"$BATS_TEST_TMPDIR/mock/fzf"
    chmod +x "$BATS_TEST_TMPDIR/mock/fzf"
    run env PATH="$BATS_TEST_TMPDIR/mock:$PATH" WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    grep -F '# generated completion' "$XDG_CONFIG_HOME/workseed/shell/completions.bash"
    grep -F '# generated completion' "$XDG_CONFIG_HOME/workseed/shell/completions.zsh"
}
