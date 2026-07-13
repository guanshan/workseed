#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share"
    mkdir -p "$HOME/bin" "$BATS_TEST_TMPDIR/mock"
    export PATH="$BATS_TEST_TMPDIR/mock:$PATH"
    export WORKSEED_ROOT="$REPO_ROOT"
    source "$REPO_ROOT/lib/output.sh"
    source "$REPO_ROOT/adapters/binary.sh"
    source "$REPO_ROOT/steps/docker.sh"
}

@test "binary install rejects mismatched checksum without destination" {
    printf 'payload' >"$BATS_TEST_TMPDIR/asset"
    run ws_binary_install_file demo "$BATS_TEST_TMPDIR/asset" deadbeef "$HOME/bin/demo"
    [ "$status" -eq 1 ]
    [ ! -e "$HOME/bin/demo" ]
}

@test "binary install atomically installs verified file" {
    printf '#!/bin/sh\nexit 0\n' >"$BATS_TEST_TMPDIR/asset"
    sum=$(ws_binary_checksum "$BATS_TEST_TMPDIR/asset")
    run ws_binary_install_file demo "$BATS_TEST_TMPDIR/asset" "$sum" "$HOME/bin/demo"
    [ "$status" -eq 0 ]
    [ -x "$HOME/bin/demo" ]
}

@test "archive install is atomic when executable preparation fails" {
    printf payload >"$BATS_TEST_TMPDIR/asset"
    printf original >"$HOME/bin/tool"
    chmod() { return 74; }
    export -f chmod

    run ws_binary_install_archive "$BATS_TEST_TMPDIR/asset" raw tool "$HOME/bin/tool"

    [ "$status" -eq 1 ]
    [ "$(cat "$HOME/bin/tool")" = original ]
}

@test "raw binary install propagates chmod failure" {
    printf payload >"$BATS_TEST_TMPDIR/asset"
    sum=$(ws_binary_checksum "$BATS_TEST_TMPDIR/asset")
    chmod() { return 74; }
    export -f chmod

    run ws_binary_install_file demo "$BATS_TEST_TMPDIR/asset" "$sum" "$HOME/bin/demo"

    [ "$status" -eq 1 ]
    [ ! -e "$HOME/bin/demo" ]
}

@test "docker stopped daemon is warn and never install" {
    cat >"$BATS_TEST_TMPDIR/mock/docker" <<'SH'
#!/bin/sh
case "$*" in
  --version) echo 'Docker version 27.0.0'; exit 0 ;;
  'compose version') echo 'Docker Compose version v2.0'; exit 0 ;;
  info) echo 'Cannot connect to the Docker daemon' >&2; exit 1 ;;
esac
SH
    chmod +x "$BATS_TEST_TMPDIR/mock/docker"
    run ws_docker_probe
    [ "$status" -eq 0 ]
    [ "$output" = daemon-stopped ]
}

@test "docker permission failure is distinguished" {
    sed 's/Cannot connect to the Docker daemon/permission denied/' "$BATS_TEST_TMPDIR/mock/docker" >"$BATS_TEST_TMPDIR/mock/docker.new" 2>/dev/null || true
    if [ ! -s "$BATS_TEST_TMPDIR/mock/docker.new" ]; then
        printf '#!/bin/sh\ncase "$*" in --version) exit 0;; "compose version") exit 0;; info) echo "permission denied" >&2; exit 1;; esac\n' >"$BATS_TEST_TMPDIR/mock/docker.new"
    fi
    mv "$BATS_TEST_TMPDIR/mock/docker.new" "$BATS_TEST_TMPDIR/mock/docker"
    chmod +x "$BATS_TEST_TMPDIR/mock/docker"
    run ws_docker_probe
    [ "$status" -eq 0 ]
    [ "$output" = socket-permission ]
}
