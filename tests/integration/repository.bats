#!/usr/bin/env bats

setup() { export REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/../.." && pwd)"; }

@test "repository has required collaboration files" {
    for path in AGENTS.md CLAUDE.md LICENSE README.md README.zh-CN.md CONTRIBUTING.md SECURITY.md CHANGELOG.md .github/ISSUE_TEMPLATE/bug.yml .github/ISSUE_TEMPLATE/feature.yml .github/pull_request_template.md; do
        [ -e "$REPO_ROOT/$path" ]
    done
    [ -L "$REPO_ROOT/CLAUDE.md" ]
}

@test "published documentation has no stale repository coordinate" {
    run rg -n 'gaussguan/workseed' "$REPO_ROOT" --glob '!.git/**' --glob '!docs/superpowers/**' --glob '!tests/**'
    [ "$status" -eq 1 ]
}

@test "ci pins bats and covers requested systems" {
    ci=$(cat "$REPO_ROOT/.github/workflows/ci.yml")
    [[ "$ci" == *'BATS_VERSION: 1.12.0'* ]]
    [[ "$ci" == *'macos-14'* ]]
    [[ "$ci" == *'macos-15-intel'* ]]
    [[ "$ci" == *'ubuntu-22.04'* ]]
    [[ "$ci" == *'debian:12'* ]]
    [[ "$ci" == *'fedora:'* ]]
    [[ "$ci" == *'rockylinux:9'* ]]
    [[ "$ci" == *'ubuntu-24.04-arm'* ]]
    [[ "$ci" == *'check-binary-assets.sh'* ]]
    [[ "$ci" == *'ripgrep'* ]]
    [[ "$ci" == *"if: runner.os == 'macOS'"* ]]
    [[ "$ci" == *'run: make test-native'* ]]
    [[ "$ci" != *'actions/checkout@v4'* ]]
    [[ "$ci" == *'actions/checkout@9c091bb21b7c1c1d1991bb908d89e4e9dddfe3e0 # v7'* ]]
}

@test "ci applies the node profile on isolated Apple Silicon and Intel macOS runners" {
    ci=$(cat "$REPO_ROOT/.github/workflows/ci.yml")
    [[ "$ci" == *'macos-apply:'* ]]
    [[ "$ci" == *'os: [macos-14, macos-15-intel]'* ]]
    [[ "$ci" == *'HOME: ${{ runner.temp }}/workseed-home'* ]]
    [[ "$ci" == *'XDG_DATA_HOME: ${{ runner.temp }}/workseed-data'* ]]
    [ "$(grep -c 'brew install bash' "$REPO_ROOT/.github/workflows/ci.yml")" -eq 2 ]
    [ "$(grep -c './workseed apply --profile node --yes' "$REPO_ROOT/.github/workflows/ci.yml")" -eq 2 ]
    [[ "$ci" == *'export PATH="$XDG_DATA_HOME/fnm:$PATH"'* ]]
    [[ "$ci" == *'"$XDG_DATA_HOME/fnm/fnm" env --shell bash'* ]]
    [[ "$ci" == *'export PNPM_HOME="$XDG_DATA_HOME/pnpm"'* ]]
    [[ "$ci" == *'export PATH="$PNPM_HOME/bin:$PATH"'* ]]
    [[ "$ci" == *'VIMRC_MODE=copy'* ]]
    [[ "$ci" == *'cmp "$HOME/source.vim" "$HOME/.vimrc"'* ]]
    for command in 'fnm --version' 'node --version' 'npm --version' 'pnpm --version'; do
        [[ "$ci" == *"$command"* ]]
    done
}

@test "readmes expose matching verifiable repository badges and URLs" {
    for readme in README.md README.zh-CN.md; do
        content=$(cat "$REPO_ROOT/$readme")
        [[ "$content" == *'actions/workflows/ci.yml/badge.svg?branch=main'* ]]
        [[ "$content" == *'actions/workflows/release.yml/badge.svg'* ]]
        [[ "$content" == *'releases/latest'* ]]
        [[ "$content" == *'License-MIT'* ]]
        [[ "$content" == *'Platforms-macOS%20%7C%20Linux'* ]]
        [[ "$content" == *'github.com/guanshan/workseed'* ]]
        [[ "$content" != *'github.com/gaussguan/workseed'* ]]
    done
}

@test "unit tests use the portable checksum adapter" {
    run rg -n 'sha256sum' "$REPO_ROOT/tests/unit"
    [ "$status" -eq 1 ]
}

@test "original specification accepts the implemented JSON command surface" {
    spec=$(cat "$REPO_ROOT/docs/specs/workseed-design.md")
    [[ "$spec" == *'workseed doctor [--json]'* ]]
    [[ "$spec" == *'workseed plan [--preset <name> | --profile <names>] [--config <path>] [--json]'* ]]
    [[ "$spec" == *'仅 `doctor` 和 `plan` 接受 `--json`'* ]]
    [[ "$spec" != *'P0 不暴露可用的 `--json`'* ]]
    [[ "$spec" != *'P1 再加入稳定 JSON 输出'* ]]
}

@test "release names all required assets and validates version" {
    release=$(cat "$REPO_ROOT/.github/workflows/release.yml")
    [[ "$release" == *'bootstrap.sh'* ]]
    [[ "$release" == *'workseed-${TAG}.tar.gz'* ]]
    [[ "$release" == *'sha256sum'* ]]
    [[ "$release" == *'VERSION'* ]]
    [[ "$release" == *'actions/checkout@9c091bb21b7c1c1d1991bb908d89e4e9dddfe3e0 # v7'* ]]
    [[ "$release" == *'--draft --generate-notes'* ]]
    [[ "$release" == *'gh release download'* ]]
    [[ "$release" == *'--draft=false'* ]]
    [[ "$release" == *'^v(0|[1-9][0-9]*)'* ]]
    [[ "$release" == *'sh downloaded/bootstrap.sh --version "$TAG" --yes'* ]]
    [[ "$release" == *'"$HOME/.local/bin/workseed" version'* ]]
    [ "$(grep -c 'VERSION_VALUE=$(cat VERSION)' "$REPO_ROOT/.github/workflows/release.yml")" -eq 2 ]
}

@test "readmes use matching section order and pinned tag" {
    version=$(cat "$REPO_ROOT/VERSION")
    run grep -F "WORKSEED_VERSION=v$version" "$REPO_ROOT/README.md"
    [ "$status" -eq 0 ]
    run grep -F "WORKSEED_VERSION=v$version" "$REPO_ROOT/README.zh-CN.md"
    [ "$status" -eq 0 ]
    run grep -F "## [$version]" "$REPO_ROOT/CHANGELOG.md"
    [ "$status" -eq 0 ]
    [ "$(grep '^## ' "$REPO_ROOT/README.md" | wc -l)" -eq "$(grep '^## ' "$REPO_ROOT/README.zh-CN.md" | wc -l)" ]
}

@test "contributing guide documents the Fedora support maintenance point" {
    run grep -F 'Fedora 43 and 44' "$REPO_ROOT/CONTRIBUTING.md"
    [ "$status" -eq 0 ]
    run grep -F 'lib/platform.sh' "$REPO_ROOT/CONTRIBUTING.md"
    [ "$status" -eq 0 ]
}
