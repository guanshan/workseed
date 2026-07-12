#!/usr/bin/env bash
ws_brew_is_installed() { brew list --formula "$1" >/dev/null 2>&1 || brew list --cask "$1" >/dev/null 2>&1; }
ws_brew_install() {
    local -a formulas=() casks=() package name
    for package in "$@"; do
        if [[ $package == cask:* ]]; then
            name=${package#cask:}
            ws_brew_is_installed "$name" || casks+=("$name")
        else
            ws_brew_is_installed "$package" || formulas+=("$package")
        fi
    done
    ((${#formulas[@]} == 0)) || brew install "${formulas[@]}" || return 1
    ((${#casks[@]} == 0)) || brew install --cask "${casks[@]}"
}
