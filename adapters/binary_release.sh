#!/usr/bin/env bash
# shellcheck disable=SC2034 # Installation metadata is consumed by the calling step.
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/binary.sh"

ws_binary_release_row() {
    local name=$1 platform=$2 arch=$3
    awk -F '\t' -v n="$name" -v p="$platform" -v a="$arch" 'NR>1 && $1==n && $2==p && $3==a {print; exit}' "$WORKSEED_ROOT/manifests/binaries.tsv"
}

ws_binary_release_install() {
    local name=$1 platform=$2 arch=$3 row _name _platform _arch repository tag asset format member command digest
    local cache payload actual destination
    row=$(ws_binary_release_row "$name" "$platform" "$arch") || return 1
    [[ -n $row ]] || return 1
    IFS=$'\t' read -r _name _platform _arch repository tag asset format member command digest <<<"$row"
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || return 1
    cache=${XDG_CACHE_HOME:-$HOME/.cache}/workseed/releases/$repository/$tag
    mkdir -p "$cache"
    payload=$cache/$asset
    ws_binary_download "https://github.com/$repository/releases/download/$tag/$asset" "$payload" || return 1
    actual=$(ws_binary_checksum "$payload") || return 1
    [[ $actual == "$digest" ]] || {
        ws_output_status FAIL "$name checksum mismatch"
        return 1
    }
    destination=$HOME/.local/bin/$command
    if [[ $format == raw ]]; then
        ws_binary_install_file "$name" "$payload" "$digest" "$destination" || return 1
    else
        ws_binary_install_archive "$payload" "$format" "$member" "$destination" || return 1
    fi
    WORKSEED_BINARY_VERSION=$tag
    WORKSEED_BINARY_SOURCE=https://github.com/$repository/releases/download/$tag/$asset
    WORKSEED_BINARY_SHA256=$digest
}
