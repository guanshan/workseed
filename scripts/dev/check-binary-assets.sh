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
exit "$failed"
