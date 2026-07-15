#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CACHE_HOME="$HOME/.cache"
    mkdir -p "$HOME"
    source "$REPO_ROOT/lib/manifest.sh"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/adapters/binary_release.sh"
    source "$REPO_ROOT/steps/binaries.sh"
}

@test "every binary fallback has both linux architectures" {
    for tool in bat direnv hyperfine eza git-delta duf dust procs shfmt yq tlrc starship; do
        [ "$(awk -F '\t' -v t="$tool" 'NR>1 && $1==t && $2=="linux" {n++} END{print n+0}' "$REPO_ROOT/manifests/binaries.tsv")" -eq 2 ]
    done
}

@test "platform override manifest has a valid schema and known tools" {
    header=$(head -n1 "$REPO_ROOT/manifests/platform-overrides.tsv")
    [ "$header" = $'name\tos_id\tsource' ]
    run awk -F '\t' 'NF != 3 || (NR > 1 && ($1 == "" || $2 == "" || $3 == "")) {print NR; bad=1} END{exit bad}' \
        "$REPO_ROOT/manifests/platform-overrides.tsv"
    [ "$status" -eq 0 ]
    while IFS=$'\t' read -r tool _os_id _source; do
        [ "$tool" = name ] && continue
        [ -n "$(ws_manifest_field "$tool" profile)" ]
    done <"$REPO_ROOT/manifests/platform-overrides.tsv"
}

@test "font manifest pins a SHA-256 for every asset" {
    header=$(head -n1 "$REPO_ROOT/manifests/fonts.tsv")
    [ "$header" = $'name\trepository\ttag\tasset\tfamily\tsha256' ]
    run awk -F '\t' 'NF != 6 || (NR > 1 && $6 !~ /^[0-9a-f]{64}$/) {print NR; bad=1} END{exit bad}' "$REPO_ROOT/manifests/fonts.tsv"
    [ "$status" -eq 0 ]
}

@test "tool manifest has complete fixed-width schema" {
    header=$(head -n1 "$REPO_ROOT/manifests/tools.tsv")
    [ "$header" = $'name\tprofile\tcommand\tmacos\tapt\tdnf\tcategory\tprobe\tdepends' ]
    run awk -F '\t' 'NF != 9 {print NR ":" NF; bad=1} END{exit bad}' "$REPO_ROOT/manifests/tools.tsv"
    [ "$status" -eq 0 ]
}

@test "binary manifest pins a SHA-256 for every asset" {
    header=$(head -n1 "$REPO_ROOT/manifests/binaries.tsv")
    [ "$header" = $'name\tplatform\tarch\trepository\ttag\tasset\tformat\tmember\tcommand\tsha256' ]
    run awk -F '\t' 'NF != 10 || (NR > 1 && $10 !~ /^[0-9a-f]{64}$/) {print NR; bad=1} END{exit bad}' "$REPO_ROOT/manifests/binaries.tsv"
    [ "$status" -eq 0 ]
}

@test "binary fallback rows never reach system package adapter" {
    source "$REPO_ROOT/steps/system_packages.sh"
    ws_apt_install() { printf 'called'; }
    export -f ws_apt_install
    run ws_system_packages_apply apt $'install\teza\tinstall\tbinary:eza\tno\tcommand=eza'
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "binary step continues after one failure and returns one" {
    ws_binary_release_install() { [[ $1 != eza ]]; }
    export -f ws_binary_release_install
    plan=$'install\teza\tinstall\tbinary:eza\tno\tcommand=eza\ninstall\tdust\tinstall\tbinary:dust\tno\tcommand=dust'
    run ws_binaries_apply linux x86_64 "$plan"
    [ "$status" -eq 1 ]
    [[ "$output" == *'FAIL'* ]]
    [[ "$output" == *'DONE'* ]]
}

@test "binary installer exposes version source and digest metadata" {
    printf 'payload' >"$BATS_TEST_TMPDIR/asset"
    sum=$(ws_binary_checksum "$BATS_TEST_TMPDIR/asset")
    ws_binary_download() { cp "$BATS_TEST_TMPDIR/asset" "$2"; }
    ws_binary_release_row() { printf 'demo\tlinux\tx86_64\towner/repo\tv1\tasset\traw\tasset\tdemo\t%s\n' "$sum"; }
    ws_binary_test_install() {
        ws_binary_release_install demo linux x86_64
        printf '%s|%s|%s\n' "$WORKSEED_BINARY_VERSION" "$WORKSEED_BINARY_SOURCE" "$WORKSEED_BINARY_SHA256"
    }
    export -f ws_binary_download ws_binary_release_row ws_binary_test_install
    run ws_binary_test_install
    [ "$status" -eq 0 ]
    [ "$output" = "v1|https://github.com/owner/repo/releases/download/v1/asset|$sum" ]
}

@test "binary installer fails closed on a pinned checksum mismatch" {
    printf 'payload' >"$BATS_TEST_TMPDIR/asset"
    ws_binary_download() { cp "$BATS_TEST_TMPDIR/asset" "$2"; }
    ws_binary_release_row() { printf 'demo\tlinux\tx86_64\towner/repo\tv1\tasset\traw\tasset\tdemo\t%s\n' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; }
    export -f ws_binary_download ws_binary_release_row

    run ws_binary_release_install demo linux x86_64
    [ "$status" -eq 1 ]
    [[ "$output" == *'checksum mismatch'* ]]
}

@test "binary release preserves installation substep failure" {
    printf payload >"$BATS_TEST_TMPDIR/asset"
    sum=$(ws_binary_checksum "$BATS_TEST_TMPDIR/asset")
    ws_binary_download() { cp "$BATS_TEST_TMPDIR/asset" "$2"; }
    ws_binary_release_row() { printf 'demo\tlinux\tx86_64\towner/repo\tv1\tasset\traw\tasset\tdemo\t%s\n' "$sum"; }
    ws_binary_install_file() { return 73; }
    export -f ws_binary_download ws_binary_release_row ws_binary_install_file

    run ws_binary_release_install demo linux x86_64

    [ "$status" -eq 1 ]
    [ -z "${WORKSEED_BINARY_VERSION:-}" ]
}
