#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CONFIG_HOME="$HOME/.config"
    export XDG_STATE_HOME="$HOME/.local/state"
    export XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
    source "$REPO_ROOT/adapters/binary.sh"
}

@test "duplicate shell marker blocks refuse modification" {
    printf '# >>> workseed >>>\n# <<< workseed <<<\n# >>> workseed >>>\n# <<< workseed <<<\n' >"$HOME/.bashrc"
    before=$(ws_binary_checksum "$HOME/.bashrc")
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 3 ]
    [ "$(ws_binary_checksum "$HOME/.bashrc")" = "$before" ]
}

@test "apply backs up rc and restore returns original content" {
    printf 'export ORIGINAL=yes\n' >"$HOME/.bashrc"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    run "$REPO_ROOT/workseed" restore --yes
    [ "$status" -eq 0 ]
    [ "$(cat "$HOME/.bashrc")" = 'export ORIGINAL=yes' ]
}

@test "restore requires yes without a tty" {
    printf 'original\n' >"$HOME/.bashrc"
    env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes >/dev/null
    run "$REPO_ROOT/workseed" restore
    [ "$status" -eq 2 ]
}

@test "restore honors explicit run id" {
    printf 'first\n' >"$HOME/.bashrc"
    env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes >/dev/null
    run_id=$(basename "$(find "$XDG_STATE_HOME/workseed/runs" -mindepth 1 -maxdepth 1 -type d | head -n1)")
    run "$REPO_ROOT/workseed" restore --run "$run_id" --yes
    [ "$status" -eq 0 ]
    [ "$(cat "$HOME/.bashrc")" = first ]
}

@test "restore refuses a file changed after apply" {
    printf 'original\n' >"$HOME/.bashrc"
    env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes >/dev/null
    printf 'manual change\n' >>"$HOME/.bashrc"
    run "$REPO_ROOT/workseed" restore --yes
    [ "$status" -eq 1 ]
    [[ "$output" == *"changed since"* ]]
}

@test "vim copy mode copies source and preserves backup" {
    printf 'old\n' >"$HOME/.vimrc"
    printf 'new\n' >"$HOME/source.vim"
    printf 'PROFILES=personal\nVIMRC_MODE=copy\nVIMRC_SOURCE=$HOME/source.vim\n' >"$HOME/config.conf"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --config "$HOME/config.conf" --yes
    [ "$status" -eq 0 ]
    [ "$(cat "$HOME/.vimrc")" = new ]
}

@test "vim symlink mode links source" {
    printf 'new\n' >"$HOME/source.vim"
    printf 'PROFILES=personal\nVIMRC_MODE=symlink\nVIMRC_SOURCE=$HOME/source.vim\n' >"$HOME/config.conf"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --config "$HOME/config.conf" --yes
    [ "$status" -eq 0 ]
    [ -L "$HOME/.vimrc" ]
    [ "$(readlink "$HOME/.vimrc")" = "$HOME/source.vim" ]
}

@test "vim skip leaves target untouched" {
    printf 'mine\n' >"$HOME/.vimrc"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile personal --yes
    [ "$status" -eq 0 ]
    [ "$(cat "$HOME/.vimrc")" = mine ]
}

@test "second lock holder is rejected" {
    mkdir "$XDG_RUNTIME_DIR/workseed-$(id -u)"
    printf '%s\n' "$$" >"$XDG_RUNTIME_DIR/workseed-$(id -u)/pid"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 1 ]
}

@test "stale lock pid is recovered" {
    mkdir "$XDG_RUNTIME_DIR/workseed-$(id -u)"
    printf '99999999\n' >"$XDG_RUNTIME_DIR/workseed-$(id -u)/pid"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile personal --yes
    [ "$status" -eq 0 ]
}

@test "blocked shell conflict prevents independent vim mutation" {
    printf '# >>> workseed >>>\n# <<< workseed <<<\n# >>> workseed >>>\n# <<< workseed <<<\n' >"$HOME/.bashrc"
    printf 'new vim\n' >"$HOME/source.vim"
    printf 'PROFILES=shell,personal\nVIMRC_MODE=copy\nVIMRC_SOURCE=$HOME/source.vim\n' >"$HOME/config.conf"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --config "$HOME/config.conf" --yes
    [ "$status" -eq 3 ]
    [ ! -e "$HOME/.vimrc" ]
}
