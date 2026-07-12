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
}

@test "version command matches VERSION" {
    run "$REPO_ROOT/workseed" version
    [ "$status" -eq 0 ]
    [ "$output" = "$(cat "$REPO_ROOT/VERSION")" ]
}

@test "launcher resolves the installation symlink to its release root" {
    mkdir -p "$HOME/.local/bin"
    ln -s "$REPO_ROOT/workseed" "$HOME/.local/bin/workseed"

    run "$HOME/.local/bin/workseed" version

    [ "$status" -eq 0 ]
    [ "$output" = "$(cat "$REPO_ROOT/VERSION")" ]
}

@test "unknown command is a usage error" {
    run "$REPO_ROOT/workseed" unknown
    [ "$status" -eq 2 ]
}

@test "config parser rejects shell expressions" {
    printf 'VIMRC_SOURCE=$(touch %s/pwned)\n' "$HOME" >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
    [ ! -e "$HOME/pwned" ]
}

@test "config parser rejects arbitrary variables and fake home prefixes" {
    printf 'VIMRC_SOURCE=$PATH/file\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
    printf 'VIMRC_SOURCE=$HOMELESS/file\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
}

@test "config parser rejects duplicate keys and unknown excluded tools" {
    printf 'PROFILES=shell\nPROFILES=base\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
    printf 'EXCLUDED_TOOLS=not-a-tool\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
}

@test "profile resolution rejects excluded required dependencies" {
    printf 'PROFILES=node\nEXCLUDED_TOOLS=fnm\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
    printf 'PROFILES=python\nEXCLUDED_TOOLS=uv\n' >"$BATS_TEST_TMPDIR/bad.conf"
    run "$REPO_ROOT/workseed" plan --config "$BATS_TEST_TMPDIR/bad.conf"
    [ "$status" -eq 2 ]
}

@test "list-tools resolves the default profiles" {
    run "$REPO_ROOT/workseed" list-tools
    [ "$status" -eq 0 ]
    [[ "$output" == *$'ripgrep\tshell'* ]]
    [[ "$output" == *$'fnm\tnode'* ]]
    [[ "$output" == *$'docker\tcontainers'* ]]
    [[ "$output" != *$'nmap\tops'* ]]
}

@test "mac ops marks linux-only tools unsupported" {
    run "$REPO_ROOT/workseed" list-tools --profile ops --platform macos
    [ "$status" -eq 0 ]
    [[ "$output" == *$'iotop\tops\t-'* ]]
    [[ "$output" == *$'sysstat\tops\t-'* ]]
}

@test "shell configuration is idempotent" {
    mkdir -p "$HOME"
    touch "$HOME/.bashrc"
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile shell --yes
    [ "$status" -eq 0 ]
    run grep -c '^# >>> workseed >>>$' "$HOME/.bashrc"
    [ "$status" -eq 0 ]
    [ "$output" -eq 1 ]
    run find "$XDG_STATE_HOME/workseed/runs" -name checksums.tsv -type f -size +0c
    [ "$status" -eq 0 ]
    [ "$(printf '%s\n' "$output" | sed '/^$/d' | wc -l)" -eq 1 ]
}

@test "json is valid for doctor and plan" {
    run "$REPO_ROOT/workseed" doctor --json
    [ "$status" -eq 0 ]
    printf '%s' "$output" | python3 -m json.tool >/dev/null
    run "$REPO_ROOT/workseed" plan --profile shell --json
    [ "$status" -eq 0 ]
    printf '%s' "$output" | python3 -m json.tool >/dev/null
}

@test "plan json escapes unusual home paths" {
    unusual="$BATS_TEST_TMPDIR/home-quote-\"-slash-\\"
    mkdir -p "$unusual"
    run env HOME="$unusual" XDG_CONFIG_HOME="$unusual/config" "$REPO_ROOT/workseed" plan --profile personal --json
    [ "$status" -eq 0 ]
    printf '%s' "$output" | python3 -m json.tool >/dev/null
}

@test "apply yes still displays its frozen plan" {
    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile personal --yes
    [ "$status" -eq 0 ]
    [[ "$output" == STATUS*TARGET*ACTION* ]]
}
