#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$ROOT"
failed=0
for file in workseed bootstrap.sh; do
    lines=$(wc -l <"$file")
    ((lines < 150)) || {
        echo "$file exceeds 149 lines" >&2
        failed=1
    }
done
while IFS= read -r file; do
    lines=$(wc -l <"$file")
    ((lines <= 600)) || {
        echo "$file exceeds 600 lines" >&2
        failed=1
    }
done < <(find lib adapters steps cmd scripts -type f -name '*.sh')
while IFS=$'\t' read -r file function_name lines; do
    echo "$file:$function_name exceeds 50 lines ($lines)" >&2
    failed=1
done < <(awk '
    /^[a-zA-Z_][a-zA-Z0-9_]*\(\)[[:space:]]*\{/ {fn=$1; start=FNR}
    fn && /^}/ {lines=FNR-start+1; if(lines>50) print FILENAME "\t" fn "\t" lines; fn=""}
' lib/*.sh adapters/*.sh steps/*.sh cmd/*.sh scripts/*.sh scripts/dev/*.sh 2>/dev/null)
exit "$failed"
