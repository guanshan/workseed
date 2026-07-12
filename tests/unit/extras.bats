#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    mkdir -p "$HOME"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/steps/extras.sh"
}

@test "extras installs rust without rc mutation and bun binary" {
    ws_runtime_install_rust() { printf 'rust\n'; }
    ws_binary_release_install() { printf 'binary:%s:%s:%s\n' "$1" "$2" "$3"; }
    export -f ws_runtime_install_rust ws_binary_release_install
    run ws_extras_apply linux x86_64 $'install\trust\tinstall\truntime:rust\tno\tcommand=rustc\ninstall\tbun\tinstall\tbinary:bun\tno\tcommand=bun'
    [ "$status" -eq 0 ]
    [ "$output" = $'rust\nbinary:bun:linux:x86_64' ]
    [ ! -e "$HOME/.bashrc" ]
}

@test "bun binary manifest covers all supported OS and CPU pairs" {
    for pair in 'linux x86_64' 'linux arm64' 'macos x86_64' 'macos arm64'; do
        set -- $pair
        [ "$(awk -F '\t' -v p="$1" -v a="$2" 'NR>1&&$1=="bun"&&$2==p&&$3==a{n++}END{print n+0}' "$REPO_ROOT/manifests/binaries.tsv")" -eq 1 ]
    done
}
