#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    export XDG_RUNTIME_DIR="$BATS_TEST_TMPDIR/runtime"
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
}

@test "doctor text reports every diagnostic category" {
    run env WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" doctor
    [ "$status" -eq 0 ]
    for category in platform network disk sudo package-manager package-lock shell path rc fnm node npm corepack pnpm uv python docker docker-compose docker-buildx lock; do
        [[ "$output" == *"$category"* ]]
    done
}

@test "doctor json has stable top-level fields and check records" {
    run env WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" doctor --json
    [ "$status" -eq 0 ]
    printf '%s' "$output" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert set(d) == {"platform","distribution","architecture","checks"}; assert len(d["checks"]) >= 10; assert all(set(x)=={"name","status","detail"} for x in d["checks"])'
}

@test "doctor warns when apply lock is present without failing" {
    mkdir "$XDG_RUNTIME_DIR/workseed-$(id -u)"
    printf '%s\n' "$$" >"$XDG_RUNTIME_DIR/workseed-$(id -u)/pid"
    run env WORKSEED_DIAGNOSTICS_OFFLINE=1 "$REPO_ROOT/workseed" doctor
    [ "$status" -eq 0 ]
    [[ "$output" == *'WARN'*lock* ]]
}

@test "JSON escaping handles all external control characters" {
    source "$REPO_ROOT/lib/output.sh"
    escaped=$(ws_output_json_escape $'tab\treturn\rcontrol\x01')

    printf '"%s"' "$escaped" | python3 -c 'import json,sys; assert json.load(sys.stdin) == "tab\treturn\rcontrol\x01"'
}
