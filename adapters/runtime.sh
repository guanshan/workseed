#!/usr/bin/env bash
# shellcheck source=/dev/null
source "$WORKSEED_ROOT/adapters/binary.sh"

ws_runtime_run_installer() {
    local name=$1 url=$2
    shift 2
    local temporary
    temporary=$(mktemp -d)
    ws_binary_download "$url" "$temporary/install.sh" || {
        ws_output_status FAIL "$name installer download failed"
        rm -rf "$temporary"
        return 1
    }
    sh "$temporary/install.sh" "$@"
    local result=$?
    rm -rf "$temporary"
    return "$result"
}

ws_runtime_install_fnm() {
    FNM_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/fnm
    export FNM_DIR
    ws_runtime_run_installer fnm https://fnm.vercel.app/install \
        --skip-shell --force-no-brew --install-dir "$FNM_DIR" || return 1
    PATH=$FNM_DIR:$PATH
    export PATH
}

ws_runtime_fnm_lts() {
    eval "$(fnm env --shell bash)"
    fnm install --lts || return 1
    local version
    version=$(fnm current) || return 1
    fnm default "$version"
    node --version && npm --version
}

ws_runtime_install_pnpm() {
    local method=$1 temporary
    if [[ $method == npm ]]; then
        npm install -g pnpm || return 1
    else
        temporary=$(mktemp)
        PNPM_HOME=${XDG_DATA_HOME:-$HOME/.local/share}/pnpm
        ENV=$temporary SHELL=/bin/sh PNPM_HOME=$PNPM_HOME \
            ws_runtime_run_installer pnpm https://get.pnpm.io/install.sh || {
            rm -f "$temporary"
            return 1
        }
        rm -f "$temporary"
        PATH=$PNPM_HOME/bin:$PATH
        export PNPM_HOME PATH
    fi
    command -v pnpm >/dev/null 2>&1 && pnpm --version >/dev/null 2>&1
}

ws_runtime_install_uv() {
    UV_UNMANAGED_INSTALL=$HOME/.local/bin \
        ws_runtime_run_installer uv https://astral.sh/uv/install.sh
}

ws_runtime_uv_python() {
    uv python install || return 1
    uv python list
}

ws_runtime_install_rust() {
    RUSTUP_INIT_SKIP_PATH_CHECK=yes \
        ws_runtime_run_installer rustup https://sh.rustup.rs -y --no-modify-path --profile minimal
}
