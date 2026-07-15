#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    export WORKSEED_TEST_UNAME_S=Linux
    export WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/ubuntu-22.04-os-release"
    mkdir -p "$HOME" "$BATS_TEST_TMPDIR/mock"
    export PATH="$BATS_TEST_TMPDIR/mock:/usr/bin:/bin"
}

@test "missing runtimes are planned from official runtime channels" {
    run env WORKSEED_FORCE_MISSING=fnm,node,npm,pnpm,uv,python "$REPO_ROOT/workseed" plan --profile node,python
    [ "$status" -eq 0 ]
    [[ "$output" == *$'install\tfnm\tinstall\truntime:fnm'* ]]
    [[ "$output" == *$'install\tnode\tinstall\truntime:fnm-lts'* ]]
    [[ "$output" == *$'install\tuv\tinstall\truntime:uv'* ]]
    [[ "$output" == *$'install\tpython\tinstall\truntime:uv-stable'* ]]
}

@test "binary plan includes fixed release version" {
    run env WORKSEED_FORCE_MISSING=eza "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *$'install\teza\tinstall\tbinary:eza'*'version=v0.23.5'* ]]
}

@test "TencentOS uses binary fallbacks for packages absent from its repositories" {
    printf '#!/bin/sh\ncase "$*" in --version|info) exit 0;; "compose version"|"buildx version") exit 1;; esac\n' \
        >"$BATS_TEST_TMPDIR/mock/docker"
    chmod +x "$BATS_TEST_TMPDIR/mock/docker"
    run env WORKSEED_OS_RELEASE="$REPO_ROOT/tests/fixtures/tencentos-4.4-os-release" \
        WORKSEED_FORCE_MISSING=bat,direnv,hyperfine \
        WORKSEED_SKIP_PREREQUISITES=1 "$REPO_ROOT/workseed" plan --profile shell,containers
    [ "$status" -eq 0 ]
    [[ "$output" == *$'install\tbat\tinstall\tbinary:bat'*'version=v0.26.1'* ]]
    [[ "$output" == *$'install\tdirenv\tinstall\tbinary:direnv'*'version=v2.37.1'* ]]
    [[ "$output" == *$'install\thyperfine\tinstall\tbinary:hyperfine'*'version=v1.20.0'* ]]
    [[ "$output" == *$'install\tcompose\tinstall\tdocker-compose-plugin'* ]]
    [[ "$output" == *$'install\tbuildx\tinstall\tdocker-buildx-plugin'* ]]
}

@test "docker compose probe invokes compose version" {
    printf '#!/bin/sh\ncase "$*" in --version) exit 0;; "compose version") exit 1;; "buildx version") exit 0;; esac\n' >"$BATS_TEST_TMPDIR/mock/docker"
    chmod +x "$BATS_TEST_TMPDIR/mock/docker"
    run "$REPO_ROOT/workseed" plan --profile containers
    [ "$status" -eq 0 ]
    [[ "$output" == *$'install\tcompose\tinstall\tdocker-compose-plugin'* ]]
    [[ "$output" == *$'keep\tbuildx\tpreserve'* ]]
}

@test "fdfind and batcat satisfy fd and bat logical tools" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/fdfind"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/batcat"
    chmod +x "$BATS_TEST_TMPDIR/mock/fdfind" "$BATS_TEST_TMPDIR/mock/batcat"
    run env WORKSEED_FORCE_MISSING=fd,bat "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *$'keep\tfd\tpreserve'*'command=fdfind'* ]]
    [[ "$output" == *$'keep\tbat\tpreserve'*'command=batcat'* ]]
}

@test "docker daemon warning never plans reinstall" {
    printf '#!/bin/sh\ncase "$*" in --version) exit 0;; "compose version"|"buildx version") exit 0;; info) echo "Cannot connect to daemon" >&2; exit 1;; esac\n' >"$BATS_TEST_TMPDIR/mock/docker"
    chmod +x "$BATS_TEST_TMPDIR/mock/docker"
    run "$REPO_ROOT/workseed" plan --profile containers
    [ "$status" -eq 0 ]
    [[ "$output" == *$'warn\tdocker\tpreserve'* ]]
    [[ "$output" != *$'install\tdocker\t'* ]]
}

@test "mac build toolchain source is never passed to brew" {
    source "$REPO_ROOT/steps/system_packages.sh"
    ws_brew_install() { printf '%s' "$*"; }
    export -f ws_brew_install
    run ws_system_packages_apply brew $'blocked\tbuild-toolchain\txcode-select --install\txcode-clt\tno\tmanual prerequisite'
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "present but broken command warns instead of reinstalling" {
    printf '#!/bin/sh\nexit 9\n' >"$BATS_TEST_TMPDIR/mock/eza"
    chmod +x "$BATS_TEST_TMPDIR/mock/eza"
    run "$REPO_ROOT/workseed" plan --profile shell
    [ "$status" -eq 0 ]
    [[ "$output" == *$'warn\teza\tinspect'* ]]
    [[ "$output" != *$'install\teza\t'* ]]
}
