#!/usr/bin/env bash
ws_docker_repo_privileged() {
    if [[ ${WORKSEED_TEST_EUID:-$EUID} -eq 0 ]]; then "$@"; else sudo "$@"; fi
}
ws_docker_repo_prepare() {
    local platform=$1 distro=$2
    if [[ $platform == macos ]]; then return 0; fi
    if [[ ${WORKSEED_OS_ID:-} == tencentos ]]; then return 0; fi
    case "$distro" in
        ubuntu | debian) ws_docker_repo_apt "$distro" ;;
        fedora | rhel) ws_docker_repo_dnf "$distro" ;;
        *) return 1 ;;
    esac
}

ws_docker_repo_codename() {
    local os_release=${1:-${WORKSEED_OS_RELEASE:-/etc/os-release}}
    awk -F= '
        $1 == "VERSION_CODENAME" {
            value=substr($0, index($0, "=") + 1)
            if (value ~ /^".*"$/) value=substr(value, 2, length(value) - 2)
            if (value != "") {print value; found=1}
            exit
        }
        END {exit !found}
    ' "$os_release"
}

ws_docker_repo_apt() {
    local distro=$1 keyring=/etc/apt/keyrings/docker.asc list=/etc/apt/sources.list.d/docker.list arch codename temporary
    [[ -f $list && -f $keyring ]] && return 0
    arch=$(dpkg --print-architecture)
    codename=$(ws_docker_repo_codename "${WORKSEED_OS_RELEASE:-/etc/os-release}") || return 1
    temporary=$(mktemp -d)
    curl -fsSL "https://download.docker.com/linux/$distro/gpg" -o "$temporary/docker.asc" || {
        rm -rf "$temporary"
        return 1
    }
    printf 'deb [arch=%s signed-by=%s] https://download.docker.com/linux/%s %s stable\n' "$arch" "$keyring" "$distro" "$codename" >"$temporary/docker.list"
    ws_docker_repo_privileged install -d -m 0755 /etc/apt/keyrings
    ws_docker_repo_privileged install -m 0644 "$temporary/docker.asc" "$keyring"
    ws_docker_repo_privileged install -m 0644 "$temporary/docker.list" "$list"
    rm -rf "$temporary"
}

ws_docker_repo_dnf() {
    local distro=$1 repo_tools
    [[ -f /etc/yum.repos.d/docker-ce.repo ]] && return 0
    if ! dnf config-manager --help >/dev/null 2>&1; then
        repo_tools=$(ws_manifest_field docker-repo-tools dnf)
        ws_docker_repo_privileged dnf install -y "$repo_tools" || return 1
    fi
    if [[ $distro == fedora ]]; then
        ws_docker_repo_privileged dnf config-manager addrepo --from-repofile "https://download.docker.com/linux/fedora/docker-ce.repo"
    else
        ws_docker_repo_privileged dnf config-manager --add-repo "https://download.docker.com/linux/rhel/docker-ce.repo"
    fi
}
