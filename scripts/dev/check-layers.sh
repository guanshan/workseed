#!/usr/bin/env bash
set -euo pipefail
command -v rg >/dev/null || {
    printf 'ripgrep required\n' >&2
    exit 1
}
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT"
failed=0
report() {
    printf 'layer violation: %s\n' "$1" >&2
    failed=1
}
if rg -n '(^|[;&|][[:space:]]*)(sudo|apt-get|dnf|brew|systemctl)[[:space:]]' lib steps cmd --glob '*.sh'; then report 'privileged command outside adapters'; fi
if rg -n '(^|[;&|][[:space:]]*)(curl|wget)[[:space:]]' lib steps cmd --glob '*.sh'; then report 'network command outside adapters'; fi
if rg -n 'source .*\b(cmd|steps)/' lib adapters --glob '*.sh'; then report 'reverse source dependency'; fi
while IFS= read -r file; do
    prefix=ws_$(basename "$file" .sh | tr '-' '_')_
    while IFS= read -r function_name; do
        [[ $function_name == "$prefix"* ]] || report "function prefix in $file: $function_name must start with $prefix"
    done < <(sed -n 's/^\(ws_[a-z0-9_]*\)().*/\1/p' "$file")
done < <(find lib adapters steps cmd -type f -name '*.sh' | sort)
exit "$failed"
