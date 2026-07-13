#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
TEMP=$(mktemp -d)
trap 'rm -rf "$TEMP"' EXIT
failed=0
while IFS=$'\t' read -r name _platform arch repository tag asset _format _member _command expected; do
    [[ $name == name ]] && continue
    key=${repository//\//_}-$tag
    metadata=$TEMP/$key.html
    [[ -f $metadata ]] || curl -fsSL "https://github.com/$repository/releases/expanded_assets/$tag" -o "$metadata"
    actual=$(awk -v asset="$asset" '
        index($0, "/" asset "\"") {found=1}
        found && match($0, /sha256:[0-9a-f]{64}/) {print substr($0,RSTART+7,64); exit}
    ' "$metadata")
    if [[ $actual != "$expected" ]]; then
        printf 'binary checksum drift: %s %s %s\n' "$name" "$arch" "$asset" >&2
        failed=1
    fi
done <"$ROOT/manifests/binaries.tsv"
while IFS=$'\t' read -r name repository tag asset _family expected; do
    [[ $name == name ]] && continue
    payload=$TEMP/$name-$asset
    curl -fsSL "https://github.com/$repository/releases/download/$tag/$asset" -o "$payload"
    if command -v sha256sum >/dev/null 2>&1; then
        actual=$(sha256sum "$payload" | awk '{print $1}')
    else
        actual=$(shasum -a 256 "$payload" | awk '{print $1}')
    fi
    if [[ $actual != "$expected" ]]; then
        printf 'font checksum drift: %s %s\n' "$name" "$asset" >&2
        failed=1
    fi
done <"$ROOT/manifests/fonts.tsv"
exit "$failed"
