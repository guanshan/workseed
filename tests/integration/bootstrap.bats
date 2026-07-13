#!/usr/bin/env bats

setup() {
    export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"
    export HOME="$BATS_TEST_TMPDIR/home"
    mkdir -p "$HOME" "$BATS_TEST_TMPDIR/mock"
}

@test "bootstrap is POSIX syntax" {
    run sh -n "$REPO_ROOT/bootstrap.sh"
    [ "$status" -eq 0 ]
}

@test "bootstrap requires a semantic release tag" {
    run sh "$REPO_ROOT/bootstrap.sh" --version main --yes
    [ "$status" -eq 2 ]
    [[ "$output" == *"vMAJOR.MINOR.PATCH"* ]]
}

@test "bootstrap rejects separators that only resemble semantic versions" {
    for version in v1x.2.3 v1.2x.3 v1.2.3x v1..3 v01.2.3 v1.2.3-rc..1 v1.2.3+build; do
        run sh "$REPO_ROOT/bootstrap.sh" --version "$version" --yes
        [ "$status" -eq 2 ]
    done
}

@test "bootstrap accepts a semantic prerelease tag" {
    printf '#!/bin/sh\nprintf Other\\n\n' >"$BATS_TEST_TMPDIR/mock/uname"
    chmod +x "$BATS_TEST_TMPDIR/mock/uname"
    run env PATH="$BATS_TEST_TMPDIR/mock:/usr/bin:/bin" /bin/sh "$REPO_ROOT/bootstrap.sh" --version v1.2.3-rc.1 --yes
    [ "$status" -eq 3 ]
    [[ "$output" != *'vMAJOR.MINOR.PATCH'* ]]
}

@test "launcher reports blocked when modern bash is unavailable" {
    mkdir "$BATS_TEST_TMPDIR/empty"
    run env PATH="$BATS_TEST_TMPDIR/empty" WORKSEED_BASH=/missing /bin/sh "$REPO_ROOT/workseed" version
    [ "$status" -eq 3 ]
    [[ "$output" == *"Bash 4.4+"* ]]
}

@test "bootstrap does not depend on git or make" {
    ! grep -Eq '(^|[;&|[:space:]])(git|make)([[:space:]]|$)' "$REPO_ROOT/bootstrap.sh"
}

@test "bootstrap never pipes a download into a shell" {
    ! grep -Eq '(curl|wget).*[|].*(sh|bash)' "$REPO_ROOT/bootstrap.sh"
}

@test "bootstrap contains explicit modern bash preparation for mac and linux" {
    grep -F 'prepare_macos_bash' "$REPO_ROOT/bootstrap.sh"
    grep -F 'prepare_linux_bash' "$REPO_ROOT/bootstrap.sh"
    grep -F 'xcode-select --install' "$REPO_ROOT/bootstrap.sh"
    grep -F 'brew install bash' "$REPO_ROOT/bootstrap.sh"
}

@test "bootstrap downloads homebrew installer before executing it" {
    grep -F 'install.sh' "$REPO_ROOT/bootstrap.sh"
    ! grep -Eq '(curl|wget).*[|].*(sh|bash)' "$REPO_ROOT/bootstrap.sh"
}

@test "bootstrap never deletes the current version directory" {
    ! grep -F 'rm -rf "$DESTINATION"' "$REPO_ROOT/bootstrap.sh"
    grep -F '[ -x "$DESTINATION/workseed" ]' "$REPO_ROOT/bootstrap.sh"
}

@test "bootstrap defaults to the published GitHub repository" {
    run grep -F 'REPOSITORY=${WORKSEED_REPOSITORY:-guanshan/workseed}' "$REPO_ROOT/bootstrap.sh"
    [ "$status" -eq 0 ]
}

@test "bootstrap propagates doctor and plan failures" {
    grep -F '"$HOME/.local/bin/workseed" doctor || exit $?' "$REPO_ROOT/bootstrap.sh"
    grep -F '"$HOME/.local/bin/workseed" plan || exit $?' "$REPO_ROOT/bootstrap.sh"
}
