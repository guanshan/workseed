#!/usr/bin/env bash
ws_output_status() {
    local status=$1
    shift
    printf '%-7s %s\n' "${status^^}" "$*"
}

ws_output_json_escape() {
    local value=$1 char escaped='' code index LC_ALL=C
    for ((index = 0; index < ${#value}; index++)); do
        char=${value:index:1}
        case "$char" in
            '"') escaped+='\"' ;;
            \\) escaped="${escaped}\\\\" ;;
            $'\b') escaped+='\b' ;;
            $'\f') escaped+='\f' ;;
            $'\n') escaped+='\n' ;;
            $'\r') escaped+='\r' ;;
            $'\t') escaped+='\t' ;;
            *)
                printf -v code '%d' "'$char"
                if ((code < 32)); then printf -v escaped '%s\\u%04x' "$escaped" "$code"; else escaped+=$char; fi
                ;;
        esac
    done
    printf '%s' "$escaped"
}
