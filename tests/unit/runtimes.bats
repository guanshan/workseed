#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export WORKSEED_ROOT="$REPO_ROOT"
    export HOME="$BATS_TEST_TMPDIR/home"
    mkdir -p "$HOME/.local/bin" "$BATS_TEST_TMPDIR/mock"
    export PATH="$BATS_TEST_TMPDIR/mock:$HOME/.local/bin:$PATH"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/adapters/runtime.sh"
    source "$REPO_ROOT/steps/node.sh"
    source "$REPO_ROOT/steps/python.sh"
}

@test "fnm installer uses the managed install directory" {
    export XDG_DATA_HOME="$BATS_TEST_TMPDIR/Application Support"
    ws_runtime_run_installer() { printf '%s\n' "$@"; }
    export -f ws_runtime_run_installer

    run ws_runtime_install_fnm

    [ "$status" -eq 0 ]
    [[ "$output" == *$'--install-dir\n'"$XDG_DATA_HOME/fnm"* ]]
    [[ "$output" == *--force-no-brew* ]]
}

@test "pnpm standalone adds its bin directory to PATH" {
    ws_runtime_run_installer() {
        mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/pnpm/bin"
        printf '#!/bin/sh\nprintf "10.0.0\\n"\n' >"${XDG_DATA_HOME:-$HOME/.local/share}/pnpm/bin/pnpm"
        chmod +x "${XDG_DATA_HOME:-$HOME/.local/share}/pnpm/bin/pnpm"
    }
    ws_runtime_test_pnpm_path() {
        ws_runtime_install_pnpm standalone
        printf '%s\n' "$PATH"
    }
    export -f ws_runtime_run_installer ws_runtime_test_pnpm_path

    run ws_runtime_test_pnpm_path

    [ "$status" -eq 0 ]
    [[ "$output" == "${XDG_DATA_HOME:-$HOME/.local/share}/pnpm/bin:"* ]]
}

@test "pnpm standalone rejects a successful installer without pnpm" {
    ws_runtime_run_installer() { :; }
    export -f ws_runtime_run_installer
    mkdir "$BATS_TEST_TMPDIR/no-pnpm"
    ln -s "$(command -v mktemp)" "$BATS_TEST_TMPDIR/no-pnpm/mktemp"
    ln -s "$(command -v rm)" "$BATS_TEST_TMPDIR/no-pnpm/rm"
    export PATH="$BATS_TEST_TMPDIR/no-pnpm"

    run ws_runtime_install_pnpm standalone

    [ "$status" -eq 1 ]
}

@test "pnpm standalone preserves installer failure" {
    ws_runtime_run_installer() { return 42; }
    export -f ws_runtime_run_installer

    run ws_runtime_install_pnpm standalone

    [ "$status" -eq 1 ]
    [ ! -e "$HOME/.local/share/pnpm/bin/pnpm" ]
}

@test "pnpm npm method preserves installer failure despite an existing pnpm" {
    printf '#!/bin/sh\nexit 42\n' >"$BATS_TEST_TMPDIR/mock/npm"
    printf '#!/bin/sh\nprintf "10.0.0\\n"\n' >"$BATS_TEST_TMPDIR/mock/pnpm"
    chmod +x "$BATS_TEST_TMPDIR/mock/npm" "$BATS_TEST_TMPDIR/mock/pnpm"

    run ws_runtime_install_pnpm npm

    [ "$status" -eq 1 ]
}

@test "node step installs fnm before lts and pnpm" {
    export WORKSEED_FORCE_MISSING=fnm,node,pnpm
    ws_runtime_install_fnm() {
        printf 'fnm\n' >>"$BATS_TEST_TMPDIR/order"
        printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/fnm"
        chmod +x "$BATS_TEST_TMPDIR/mock/fnm"
    }
    ws_runtime_fnm_lts() { printf 'node\n' >>"$BATS_TEST_TMPDIR/order"; }
    ws_runtime_install_pnpm() { printf 'pnpm:%s\n' "$1" >>"$BATS_TEST_TMPDIR/order"; }
    export -f ws_runtime_install_fnm ws_runtime_fnm_lts ws_runtime_install_pnpm
    run ws_node_apply auto linux x86_64
    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/order")" = $'fnm\nnode\npnpm:standalone' ]
}

@test "system Node does not replace an fnm-managed LTS" {
    printf '#!/bin/sh\ncase "$1" in current) echo system;; esac\n' >"$BATS_TEST_TMPDIR/mock/fnm"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/node"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/pnpm"
    chmod +x "$BATS_TEST_TMPDIR/mock/fnm" "$BATS_TEST_TMPDIR/mock/node" "$BATS_TEST_TMPDIR/mock/pnpm"
    ws_runtime_fnm_lts() { printf 'managed-lts'; }
    export -f ws_runtime_fnm_lts

    run ws_node_apply auto macos arm64

    [ "$status" -eq 0 ]
    [[ "$output" == *managed-lts* ]]
}

@test "macOS fnm source uses the managed runtime installer" {
    [ "$(awk -F '\t' '$1 == "fnm" {print $4}' "$REPO_ROOT/manifests/tools.tsv")" = runtime:fnm ]
}

@test "intel mac auto pnpm method uses npm" {
    export WORKSEED_FORCE_MISSING=pnpm,corepack
    printf '#!/bin/sh\ncase "$1" in current) echo v24.0.0;; esac\n' >"$BATS_TEST_TMPDIR/mock/fnm"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/node"
    chmod +x "$BATS_TEST_TMPDIR/mock/fnm" "$BATS_TEST_TMPDIR/mock/node"
    ws_runtime_install_pnpm() { printf '%s' "$1"; }
    export -f ws_runtime_install_pnpm
    run ws_node_apply auto macos x86_64
    [ "$status" -eq 0 ]
    [ "$output" = npm ]
}

@test "node step never invokes corepack" {
    printf '#!/bin/sh\necho invoked >>"%s"\n' "$BATS_TEST_TMPDIR/corepack-called" >"$BATS_TEST_TMPDIR/mock/corepack"
    printf '#!/bin/sh\ncase "$1" in current) echo v24.0.0;; esac\n' >"$BATS_TEST_TMPDIR/mock/fnm"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/node"
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/pnpm"
    chmod +x "$BATS_TEST_TMPDIR/mock/"*
    run ws_node_apply auto linux x86_64
    [ "$status" -eq 0 ]
    [ ! -e "$BATS_TEST_TMPDIR/corepack-called" ]
}

@test "python step installs uv before managed python" {
    export WORKSEED_FORCE_MISSING=uv
    ws_runtime_install_uv() {
        printf 'uv\n' >>"$BATS_TEST_TMPDIR/order"
        printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/mock/uv"
        chmod +x "$BATS_TEST_TMPDIR/mock/uv"
    }
    ws_runtime_uv_python() { printf 'python\n' >>"$BATS_TEST_TMPDIR/order"; }
    export -f ws_runtime_install_uv ws_runtime_uv_python
    run ws_python_apply
    [ "$status" -eq 0 ]
    [ "$(cat "$BATS_TEST_TMPDIR/order")" = $'uv\npython' ]
}

@test "python step keeps an existing uv managed python" {
    printf '#!/bin/sh\ncase "$*" in "python dir") echo "%s/uv/python";; "python list --only-installed") echo "cpython %s/uv/python/cpython/bin/python";; esac\n' "$XDG_DATA_HOME" "$XDG_DATA_HOME" >"$BATS_TEST_TMPDIR/mock/uv"
    chmod +x "$BATS_TEST_TMPDIR/mock/uv"
    ws_runtime_uv_python() { printf 'install-called'; }
    export -f ws_runtime_uv_python
    run ws_python_apply
    [ "$status" -eq 0 ]
    [[ "$output" == *KEEP* ]]
    [[ "$output" != *install-called* ]]
}

@test "managed shell template adds fnm and pnpm homes" {
    grep -F 'FNM_DIR=' "$REPO_ROOT/templates/shell/common.sh"
    grep -F 'PNPM_HOME=' "$REPO_ROOT/templates/shell/common.sh"
    grep -F 'PATH="$PNPM_HOME/bin:$PATH"' "$REPO_ROOT/templates/shell/common.sh"
}

@test "fnm failure skips dependent node and pnpm" {
    export WORKSEED_FORCE_MISSING=fnm,node,pnpm,corepack
    ws_runtime_install_fnm() { return 1; }
    ws_runtime_fnm_lts() { printf 'node-called'; }
    ws_runtime_install_pnpm() { printf 'pnpm-called'; }
    export -f ws_runtime_install_fnm ws_runtime_fnm_lts ws_runtime_install_pnpm
    run ws_node_apply auto linux x86_64
    [ "$status" -eq 1 ]
    [[ "$output" == *SKIP*Node.js* ]]
    [[ "$output" == *SKIP*pnpm* ]]
    [[ "$output" != *called* ]]
}
