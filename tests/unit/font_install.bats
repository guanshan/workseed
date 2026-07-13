#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share"
    mkdir -p "$HOME"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/adapters/font_release.sh"
}

@test "font installer atomically installs verified ttf files" {
    mkdir -p "$BATS_TEST_TMPDIR/source"
    printf font >"$BATS_TEST_TMPDIR/source/FiraCodeNerdFont-Regular.ttf"
    (cd "$BATS_TEST_TMPDIR/source" && zip -q "$BATS_TEST_TMPDIR/font.zip" ./*.ttf)
    sum=$(ws_binary_checksum "$BATS_TEST_TMPDIR/font.zip")
    ws_binary_download() { cp "$BATS_TEST_TMPDIR/font.zip" "$2"; }
    ws_font_release_row() { printf 'firacode-nerd-font\towner/fonts\tv1\tFont.zip\tFiraCodeNerdFont\t%s\n' "$sum"; }
    fc-cache() { : >"$BATS_TEST_TMPDIR/fc-cache-called"; }
    export -f ws_binary_download ws_font_release_row fc-cache

    run ws_font_release_install firacode-nerd-font

    [ "$status" -eq 0 ]
    [ -f "$BATS_TEST_TMPDIR/fc-cache-called" ]
    [ -f "$XDG_DATA_HOME/fonts/workseed/FiraCodeNerdFont-v1/FiraCodeNerdFont-Regular.ttf" ]
}

@test "font installer rejects a checksum mismatch without destination" {
    printf invalid >"$BATS_TEST_TMPDIR/font.zip"
    ws_binary_download() { cp "$BATS_TEST_TMPDIR/font.zip" "$2"; }
    ws_font_release_row() { printf 'firacode-nerd-font\towner/fonts\tv1\tFont.zip\tFiraCodeNerdFont\t%s\n' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa; }
    export -f ws_binary_download ws_font_release_row

    run ws_font_release_install firacode-nerd-font

    [ "$status" -eq 1 ]
    [ ! -e "$XDG_DATA_HOME/fonts/workseed/FiraCodeNerdFont-v1" ]
}
