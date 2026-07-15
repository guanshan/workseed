#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export WORKSEED_TEST_UNAME_S=Linux
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    mkdir -p "$HOME"
}

@test "platform detection can use a Linux fixture on a non-Linux test host" {
    source "$REPO_ROOT/lib/platform.sh"
    uname() { case "$1" in -s) printf 'Darwin\n' ;; -m) printf 'arm64\n' ;; esac }
    export -f uname
    export WORKSEED_TEST_UNAME_S=Linux

    ws_platform_detect

    [ "$WORKSEED_PLATFORM" = linux ]
    [ "$WORKSEED_DISTRO" = ubuntu ]
}

@test "unknown profile is usage error" {
    run "$REPO_ROOT/workseed" plan --profile unknown
    [ "$status" -eq 2 ]
}

@test "unknown extra tool is usage error" {
    printf 'EXTRA_TOOLS=not-a-tool\n' >"$HOME/config.conf"
    run "$REPO_ROOT/workseed" plan --config "$HOME/config.conf"
    [ "$status" -eq 2 ]
}

@test "unknown linux distribution blocks plan and apply" {
    printf 'ID=mystery\nVERSION_ID=1\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan
    [ "$status" -eq 3 ]
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" apply --yes
    [ "$status" -eq 3 ]
}

@test "below-minimum distribution version blocks plan" {
    printf 'ID=ubuntu\nVERSION_ID=20.04\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan
    [ "$status" -eq 3 ]
}

@test "supported minimum Ubuntu version plans" {
    printf 'ID=ubuntu\nVERSION_ID=22.04\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan --profile personal
    [ "$status" -eq 0 ]
}

@test "Rocky with mixed ID_LIKE is recognized as RHEL compatible" {
    printf 'ID=rocky\nID_LIKE="rhel centos fedora"\nVERSION_ID=9.3\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan --profile personal
    [ "$status" -eq 0 ]
}

@test "TencentOS Server 4 is recognized as a supported DNF platform" {
    printf 'ID=tencentos\nID_LIKE=tencentos\nVERSION_ID=4.4\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan --profile personal
    [ "$status" -eq 0 ]
}

@test "TencentOS Server 3 remains below the supported version" {
    printf 'ID=tencentos\nID_LIKE="rhel fedora centos"\nVERSION_ID=3.3\n' >"$HOME/os-release"
    run env WORKSEED_OS_RELEASE="$HOME/os-release" "$REPO_ROOT/workseed" plan --profile personal
    [ "$status" -eq 3 ]
}

@test "json flag on unsupported command is usage error" {
    run "$REPO_ROOT/workseed" list-tools --json
    [ "$status" -eq 2 ]
}

@test "apply rejects json and restore rejects profile" {
    run "$REPO_ROOT/workseed" apply --json --yes
    [ "$status" -eq 2 ]
    run "$REPO_ROOT/workseed" restore --profile shell --yes
    [ "$status" -eq 2 ]
}

@test "plan rejects yes and restore rejects config" {
    run "$REPO_ROOT/workseed" plan --yes
    [ "$status" -eq 2 ]
    run "$REPO_ROOT/workseed" restore --config /tmp/config --yes
    [ "$status" -eq 2 ]
}

@test "list-tools validates and maps platform names" {
    run "$REPO_ROOT/workseed" list-tools --profile base --platform ubuntu
    [ "$status" -eq 0 ]
    [[ "$output" == *$'git\tbase\tgit'* ]]
    run "$REPO_ROOT/workseed" list-tools --platform windows
    [ "$status" -eq 2 ]
}

@test "list-tools reports TencentOS source overrides" {
    run "$REPO_ROOT/workseed" list-tools --profile shell --platform tencentos
    [ "$status" -eq 0 ]
    [[ "$output" == *$'bat\tshell\tbinary:bat'* ]]
    [[ "$output" == *$'direnv\tshell\tbinary:direnv'* ]]
    [[ "$output" == *$'hyperfine\tshell\tbinary:hyperfine'* ]]
}
