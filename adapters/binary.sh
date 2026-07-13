#!/usr/bin/env bash
ws_binary_checksum() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi
}

ws_binary_download() {
    local url=$1 destination=$2 _attempt
    [[ $url == https://* || ${WORKSEED_ALLOW_HTTP_FIXTURE:-0} == 1 ]] || return 1
    for _attempt in 1 2 3; do
        if command -v curl >/dev/null 2>&1; then
            curl -fL --connect-timeout 10 --max-time 300 -o "$destination" "$url" && return 0
        elif command -v wget >/dev/null 2>&1; then
            wget --https-only --timeout=300 -O "$destination" "$url" && return 0
        else
            return 1
        fi
    done
    return 1
}

ws_binary_install_executable() {
    local source=$1 destination=$2 temporary
    mkdir -p "$(dirname "$destination")" || return 1
    temporary=$(mktemp "${destination}.workseed.XXXXXX") || return 1
    cp "$source" "$temporary" || {
        rm -f "$temporary"
        return 1
    }
    chmod 0755 "$temporary" || {
        rm -f "$temporary"
        return 1
    }
    mv "$temporary" "$destination" || {
        rm -f "$temporary"
        return 1
    }
}

ws_binary_install_file() {
    local name=$1 source=$2 expected=$3 destination=$4 actual
    actual=$(ws_binary_checksum "$source") || return 1
    [[ $actual == "$expected" ]] || {
        ws_output_status FAIL "$name checksum mismatch"
        return 1
    }
    ws_binary_install_executable "$source" "$destination"
}

ws_binary_install_archive() {
    local archive=$1 format=$2 member=$3 destination=$4 temporary
    temporary=$(mktemp -d) || return 1
    case "$format" in
        tar.gz | tgz) tar -xzf "$archive" -C "$temporary" ;;
        tar.xz) tar -xJf "$archive" -C "$temporary" ;;
        zip) unzip -q "$archive" -d "$temporary" ;;
        raw) cp "$archive" "$temporary/$member" ;;
        *)
            rm -rf "$temporary"
            return 1
            ;;
    esac || {
        rm -rf "$temporary"
        return 1
    }
    [[ -f $temporary/$member ]] || {
        rm -rf "$temporary"
        return 1
    }
    ws_binary_install_executable "$temporary/$member" "$destination"
    local result=$?
    rm -rf "$temporary"
    return "$result"
}
