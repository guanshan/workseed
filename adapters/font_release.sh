#!/usr/bin/env bash
# shellcheck disable=SC2034 # Installation metadata is consumed by the calling step.
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/binary.sh"

ws_font_release_row() { ws_manifest_font_row "$1"; }

ws_font_release_install() {
    local name=$1 row _name repository tag asset family digest cache payload actual
    local fonts_root destination staging count
    row=$(ws_font_release_row "$name") || return 1
    [[ -n $row ]] || return 1
    IFS=$'\t' read -r _name repository tag asset family digest <<<"$row"
    [[ $digest =~ ^[0-9a-f]{64}$ ]] || return 1
    cache=${XDG_CACHE_HOME:-$HOME/.cache}/workseed/releases/$repository/$tag
    mkdir -p "$cache" || return 1
    payload=$cache/$asset
    ws_binary_download "https://github.com/$repository/releases/download/$tag/$asset" "$payload" || return 1
    actual=$(ws_binary_checksum "$payload") || return 1
    [[ $actual == "$digest" ]] || {
        ws_output_status FAIL "$name checksum mismatch"
        return 1
    }

    fonts_root=${XDG_DATA_HOME:-$HOME/.local/share}/fonts
    destination=$fonts_root/workseed/$family-$tag
    WORKSEED_FONT_VERSION=$tag
    WORKSEED_FONT_SOURCE=https://github.com/$repository/releases/download/$tag/$asset
    WORKSEED_FONT_SHA256=$digest
    if [[ -d $destination ]] && compgen -G "$destination/*.ttf" >/dev/null; then
        return 0
    fi
    [[ ! -e $destination ]] || return 1
    mkdir -p "$fonts_root/workseed" || return 1
    staging=$(mktemp -d "$fonts_root/workseed/.workseed-font.XXXXXX") || return 1
    unzip -q -j "$payload" '*.ttf' -d "$staging" || {
        rm -rf "$staging"
        return 1
    }
    count=$(find "$staging" -type f -name '*.ttf' | wc -l | tr -d ' ')
    ((count > 0)) || {
        rm -rf "$staging"
        return 1
    }
    chmod 0644 "$staging"/*.ttf || {
        rm -rf "$staging"
        return 1
    }
    mv "$staging" "$destination" || {
        rm -rf "$staging"
        return 1
    }
    fc-cache -f "$fonts_root" >/dev/null || {
        rm -rf "$destination"
        return 1
    }
}
