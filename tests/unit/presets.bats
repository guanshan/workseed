#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CONFIG_HOME="$HOME/.config"
    export XDG_STATE_HOME="$HOME/.local/state"
    export XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    export WORKSEED_TEST_UNAME_S=Linux
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    export WORKSEED_SKIP_PREREQUISITES=1
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
}

@test "basic preset contains base and shell only" {
    run "$REPO_ROOT/workseed" plan --preset basic

    [ "$status" -eq 0 ]
    [[ "$output" == *$'\tripgrep\t'* ]]
    [[ "$output" != *$'\tfnm\t'* ]]
    [[ "$output" != *$'\tstarship\t'* ]]
}

@test "standard preset matches the default profiles" {
    run "$REPO_ROOT/workseed" list-tools --preset standard --platform ubuntu
    [ "$status" -eq 0 ]
    standard=$output

    run "$REPO_ROOT/workseed" list-tools --platform ubuntu
    [ "$status" -eq 0 ]
    [ "$output" = "$standard" ]
}

@test "full preset includes interactive and extras but not ops" {
    run env WORKSEED_FORCE_MISSING=starship,nerd-font "$REPO_ROOT/workseed" plan --preset full

    [ "$status" -eq 0 ]
    [[ "$output" == *$'\tstarship\tinstall\tbinary:starship\t'*'version=v1.26.0'* ]]
    [[ "$output" == *$'\tnerd-font\tinstall\tfont:firacode-nerd-font\t'*'version=v3.4.0'* ]]
    [[ "$output" == *$'\trust\t'* ]]
    [[ "$output" != *$'\tnmap\t'* ]]
}

@test "macOS interactive profile uses Homebrew formula and font cask" {
    run env WORKSEED_TEST_UNAME_S=Darwin WORKSEED_TEST_MACOS_VERSION=14.0 WORKSEED_FORCE_MISSING=starship,nerd-font \
        "$REPO_ROOT/workseed" plan --profile interactive

    [ "$status" -eq 0 ]
    [[ "$output" == *$'\tnerd-font\tinstall\tcask:font-fira-code-nerd-font\t'* ]]
    [[ "$output" == *$'\tstarship\tinstall\tstarship\t'* ]]
}

@test "an existing Nerd Font is preserved" {
    mkdir -p "$XDG_DATA_HOME/fonts"
    printf font >"$XDG_DATA_HOME/fonts/ExistingNerdFont-Regular.ttf"

    run env WORKSEED_FORCE_MISSING=starship "$REPO_ROOT/workseed" plan --profile interactive

    [ "$status" -eq 0 ]
    [[ "$output" == *$'keep\tnerd-font\tpreserve'* ]]
    [[ "$output" != *$'install\tnerd-font\t'* ]]
}

@test "preset can be selected from configuration" {
    printf 'PRESET=full\n' >"$HOME/config.conf"

    run env WORKSEED_FORCE_MISSING=starship,nerd-font "$REPO_ROOT/workseed" plan --config "$HOME/config.conf"

    [ "$status" -eq 0 ]
    [[ "$output" == *$'\tstarship\t'* ]]
}

@test "unknown and conflicting preset selections are usage errors" {
    run "$REPO_ROOT/workseed" plan --preset unknown
    [ "$status" -eq 2 ]

    run "$REPO_ROOT/workseed" plan --preset full --profile shell
    [ "$status" -eq 2 ]

    printf 'PRESET=full\nPROFILES=shell\n' >"$HOME/config.conf"
    run "$REPO_ROOT/workseed" plan --config "$HOME/config.conf"
    [ "$status" -eq 2 ]

    printf 'PROFILES=\n' >"$HOME/config.conf"
    run "$REPO_ROOT/workseed" plan --config "$HOME/config.conf"
    [ "$status" -eq 2 ]
}

@test "help documents preset selection" {
    run "$REPO_ROOT/workseed" help

    [ "$status" -eq 0 ]
    [[ "$output" == *'--preset <name> | --profile <names>'* ]]
}

@test "interactive apply writes managed starship initialization" {
    touch "$HOME/.bashrc"

    run env WORKSEED_TEST_MODE=1 "$REPO_ROOT/workseed" apply --profile interactive --yes

    [ "$status" -eq 0 ]
    grep -Fq 'starship init "$WORKSEED_SHELL"' "$XDG_CONFIG_HOME/workseed/shell/interactive.sh"
    grep -Fq 'interactive.sh' "$XDG_CONFIG_HOME/workseed/shell/common.sh"
    run bash -n "$XDG_CONFIG_HOME/workseed/shell/interactive.sh"
    [ "$status" -eq 0 ]
}
