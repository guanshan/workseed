#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/steps/system_packages.sh"
}

@test "apt packages are flattened and installed in one call" {
    ws_apt_install() { printf '%s\n' "$*"; }
    export -f ws_apt_install
    plan=$'install\tgit\tinstall\tgit\tyes\tcommand=git\ninstall\tbuild-toolchain\tinstall\tbuild-essential,pkg-config\tyes\tcommand=cc\nkeep\tcurl\tpreserve\tcurl\tyes\tcommand=curl'
    run ws_system_packages_apply apt "$plan"
    [ "$status" -eq 0 ]
    [ "$output" = 'git build-essential pkg-config' ]
}

@test "package failure returns execution failure" {
    ws_dnf_install() { return 9; }
    export -f ws_dnf_install
    run ws_system_packages_apply dnf $'install\tgit\tinstall\tgit\tyes\tcommand=git'
    [ "$status" -eq 1 ]
}

@test "keep and skip rows never reach package adapter" {
    ws_brew_install() { printf 'called'; }
    export -f ws_brew_install
    run ws_system_packages_apply brew $'keep\tgit\tpreserve\tgit\tno\tcommand=git\nskip\tiotop\tunsupported\t-\tno\tcommand=iotop'
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "apt privileged helper bypasses sudo for root" {
    source "$REPO_ROOT/adapters/apt.sh"
    run env WORKSEED_TEST_EUID=0 bash -c 'source "$1/adapters/apt.sh"; ws_apt_privileged printf direct' _ "$REPO_ROOT"
    [ "$status" -eq 0 ]
    [ "$output" = direct ]
}
