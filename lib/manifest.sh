#!/usr/bin/env bash
ws_manifest_profiles() {
    local requested=$1 profile line tools='' item excluded=${WORKSEED_CONFIG_EXCLUDED_TOOLS:-}
    ws_manifest_validate_list "$excluded" || return 1
    while IFS= read -r profile; do
        line=$(awk -F= -v p="$profile" '$1==p {print $2}' "$WORKSEED_ROOT/manifests/profiles.conf")
        [[ -n $line || $profile == personal ]] || return 1
        tools+="${tools:+,}$line"
    done < <(tr ',' '\n' <<<"$requested")
    tools+=",${WORKSEED_CONFIG_EXTRA_TOOLS:-}"
    while IFS= read -r item; do
        [[ -n $item ]] || continue
        ws_manifest_field "$item" profile | grep -q . || return 1
        [[ ",$excluded," == *",$item,"* ]] || printf '%s\n' "$item"
    done < <(tr ',' '\n' <<<"$tools" | awk '!seen[$0]++')
}

ws_manifest_preset() {
    local name=$1 profiles
    profiles=$(awk -F= -v n="$name" '$1==n {print $2; exit}' "$WORKSEED_ROOT/manifests/presets.conf")
    [[ -n $profiles ]] || return 1
    printf '%s\n' "$profiles"
}

ws_manifest_validate_list() {
    local list=$1 item
    while IFS= read -r item; do
        [[ -n $item ]] || continue
        ws_manifest_field "$item" profile | grep -q . || return 1
    done < <(tr ',' '\n' <<<"$list")
}

ws_manifest_field() {
    local name=$1 field=$2
    awk -F '\t' -v n="$name" -v f="$field" 'NR==1 {for(i=1;i<=NF;i++) if($i==f)c=i; next} $1==n {print $c; exit}' "$WORKSEED_ROOT/manifests/tools.tsv"
}

ws_manifest_source() {
    local name=$1 field=$2 os_id=${3:-} source=''
    if [[ -n $os_id ]]; then
        source=$(awk -F '\t' -v n="$name" -v o="$os_id" 'NR>1 && $1==n && $2==o {print $3; exit}' \
            "$WORKSEED_ROOT/manifests/platform-overrides.tsv")
    fi
    [[ -n $source ]] || source=$(ws_manifest_field "$name" "$field")
    printf '%s\n' "$source"
}

ws_manifest_binary_tag() {
    local name=$1 platform=$2 arch=$3
    awk -F '\t' -v n="$name" -v p="$platform" -v a="$arch" 'NR>1&&$1==n&&$2==p&&$3==a{print $5;exit}' "$WORKSEED_ROOT/manifests/binaries.tsv"
}

ws_manifest_font_row() {
    local name=$1
    awk -F '\t' -v n="$name" 'NR>1 && $1==n {print; exit}' "$WORKSEED_ROOT/manifests/fonts.tsv"
}

ws_manifest_font_tag() {
    local name=$1
    awk -F '\t' -v n="$name" 'NR>1 && $1==n {print $3; exit}' "$WORKSEED_ROOT/manifests/fonts.tsv"
}

ws_manifest_dependencies_valid() {
    local resolved=$1 tool dependency
    while IFS= read -r tool; do
        dependency=$(ws_manifest_field "$tool" depends)
        [[ $dependency == - ]] && continue
        grep -qx "$dependency" <<<"$resolved" || return 1
    done <<<"$resolved"
}
