#!/usr/bin/env bash
ws_platform_normalize_arch() {
    case "${1:-$(uname -m)}" in
        x86_64 | amd64) printf 'x86_64\n' ;;
        arm64 | aarch64) printf 'arm64\n' ;;
        *) return 1 ;;
    esac
}

ws_platform_detect() {
    WORKSEED_PLATFORM=unknown WORKSEED_DISTRO=unknown WORKSEED_OS_ID=unknown WORKSEED_VERSION_ID=unknown
    case "${WORKSEED_TEST_UNAME_S:-$(uname -s)}" in
        Darwin)
            WORKSEED_PLATFORM=macos
            WORKSEED_DISTRO=macos
            WORKSEED_VERSION_ID=${WORKSEED_TEST_MACOS_VERSION:-$(sw_vers -productVersion 2>/dev/null || printf 'unknown')}
            ;;
        Linux)
            WORKSEED_PLATFORM=linux
            if [[ -r ${WORKSEED_OS_RELEASE:-/etc/os-release} ]]; then
                local id='' id_like='' version_id=''
                while IFS='=' read -r key value; do
                    value=${value%\"}
                    value=${value#\"}
                    [[ $key == ID ]] && id=$value
                    [[ $key == ID_LIKE ]] && id_like=$value
                    [[ $key == VERSION_ID ]] && version_id=$value
                done <"${WORKSEED_OS_RELEASE:-/etc/os-release}"
                WORKSEED_OS_ID=${id:-unknown}
                case "$id" in
                    ubuntu) WORKSEED_DISTRO=ubuntu ;;
                    debian) WORKSEED_DISTRO=debian ;;
                    fedora) WORKSEED_DISTRO=fedora ;;
                    rhel | centos | rocky | almalinux | tencentos) WORKSEED_DISTRO=rhel ;;
                    *)
                        case " $id_like " in
                            *rhel* | *centos*) WORKSEED_DISTRO=rhel ;;
                            *debian*) WORKSEED_DISTRO=debian ;;
                            *fedora*) WORKSEED_DISTRO=fedora ;;
                        esac
                        ;;
                esac
                WORKSEED_VERSION_ID=$version_id
            fi
            ;;
    esac
    WORKSEED_ARCH=$(ws_platform_normalize_arch "$(uname -m)") || WORKSEED_ARCH=unknown
    export WORKSEED_PLATFORM WORKSEED_DISTRO WORKSEED_OS_ID WORKSEED_ARCH WORKSEED_VERSION_ID
}

ws_platform_supported() {
    local major=${WORKSEED_VERSION_ID%%.*}
    [[ $major =~ ^[0-9]+$ ]] || return 1
    case "$WORKSEED_DISTRO" in
        macos) ((major >= 14)) ;;
        ubuntu) ((major >= 22)) ;;
        debian) ((major >= 12)) ;;
        fedora) ((major == 43 || major == 44)) ;;
        rhel)
            if [[ $WORKSEED_OS_ID == tencentos ]]; then ((major == 4)); else ((major == 9)); fi
            ;;
        *) return 1 ;;
    esac
}
