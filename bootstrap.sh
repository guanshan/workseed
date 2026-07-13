#!/bin/sh
set -eu

VERSION=
YES=0
REPOSITORY=${WORKSEED_REPOSITORY:-guanshan/workseed}
while [ "$#" -gt 0 ]; do
    case $1 in
        --version)
            [ "$#" -ge 2 ] || {
                echo "FAIL --version requires a value" >&2
                exit 2
            }
            VERSION=$2
            shift
            ;;
        --yes) YES=1 ;;
        -h | --help)
            echo "Usage: bootstrap.sh --version vMAJOR.MINOR.PATCH [--yes]"
            exit 0
            ;;
        *)
            echo "FAIL unknown option: $1" >&2
            exit 2
            ;;
    esac
    shift
done

printf '%s\n' "$VERSION" | grep -Eq '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$' || {
    echo "FAIL --version must be vMAJOR.MINOR.PATCH" >&2
    exit 2
}

download() {
    if command -v curl >/dev/null 2>&1; then
        curl -fL --connect-timeout 10 --max-time 300 -o "$2" "$1"
    elif command -v wget >/dev/null 2>&1; then
        wget --https-only --timeout=300 -O "$2" "$1"
    else
        echo "BLOCKED install curl or wget with the system package manager" >&2
        return 3
    fi
}
checksum() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum -c "$1"
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 -c "$1"
    else
        echo "BLOCKED SHA-256 tool unavailable" >&2
        return 3
    fi
}

bash_ok() {
    "$1" -c '((BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4)))' 2>/dev/null
}
prepare_macos_bash() {
    bash_ok /opt/homebrew/bin/bash || bash_ok /usr/local/bin/bash || {
        xcode-select -p >/dev/null 2>&1 || {
            echo "BLOCKED run xcode-select --install, then retry" >&2
            return 3
        }
        if command -v brew >/dev/null 2>&1; then
            BREW=brew
        elif [ -x /opt/homebrew/bin/brew ]; then
            BREW=/opt/homebrew/bin/brew
        elif [ -x /usr/local/bin/brew ]; then
            BREW=/usr/local/bin/brew
        else
            echo "WARN will run the downloaded official Homebrew installer without sudo piping" >&2
            download https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh "$TEMP/homebrew-install.sh"
            NONINTERACTIVE=$YES /bin/bash "$TEMP/homebrew-install.sh"
            [ -x /opt/homebrew/bin/brew ] && BREW=/opt/homebrew/bin/brew || BREW=/usr/local/bin/brew
        fi
        echo "WARN will run: brew install bash" >&2
        "$BREW" install bash
    }
}
prepare_linux_bash() {
    bash_ok /bin/bash && return 0
    if command -v apt-get >/dev/null 2>&1; then
        echo "WARN will run: sudo apt-get update && sudo apt-get install -y bash" >&2
        sudo apt-get update && sudo apt-get install -y bash
    elif command -v dnf >/dev/null 2>&1; then
        echo "WARN will run: sudo dnf install -y bash" >&2
        sudo dnf install -y bash
    else
        echo "BLOCKED install Bash 4.4+ with the system package manager" >&2
        return 3
    fi
}

TEMP=$(mktemp -d "${TMPDIR:-/tmp}/workseed-bootstrap.XXXXXX")
trap 'rm -rf "$TEMP"' EXIT HUP INT TERM
if [ "$YES" -ne 1 ]; then
    [ -t 0 ] || {
        echo "FAIL --yes is required without a TTY" >&2
        exit 2
    }
    printf 'Install Workseed %s into your user data directory? [y/N] ' "$VERSION"
    read -r answer
    case $answer in y | Y) ;; *) exit 0 ;; esac
fi

case $(uname -s) in
    Darwin) prepare_macos_bash ;;
    Linux) prepare_linux_bash ;;
    *)
        echo "BLOCKED unsupported operating system" >&2
        exit 3
        ;;
esac

BASE=https://github.com/$REPOSITORY/releases/download/$VERSION
ASSET=workseed-$VERSION.tar.gz
download "$BASE/$ASSET" "$TEMP/$ASSET"
download "$BASE/$ASSET.sha256" "$TEMP/$ASSET.sha256"
(cd "$TEMP" && checksum "$ASSET.sha256")
DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
DESTINATION=$DATA_HOME/workseed/versions/$VERSION
mkdir -p "$(dirname "$DESTINATION")" "$HOME/.local/bin"
STAGING=$DESTINATION.tmp.$$
rm -rf "$STAGING"
mkdir -p "$STAGING"
tar -xzf "$TEMP/$ASSET" -C "$STAGING" --strip-components=1
if [ -x "$DESTINATION/workseed" ]; then
    rm -rf "$STAGING"
elif [ -e "$DESTINATION" ]; then
    echo "BLOCKED existing version directory is incomplete: $DESTINATION" >&2
    exit 3
else
    mv "$STAGING" "$DESTINATION"
fi
ln -sfn "$DESTINATION/workseed" "$HOME/.local/bin/workseed.new"
mv -f "$HOME/.local/bin/workseed.new" "$HOME/.local/bin/workseed"
"$HOME/.local/bin/workseed" doctor || exit $?
"$HOME/.local/bin/workseed" plan || exit $?
