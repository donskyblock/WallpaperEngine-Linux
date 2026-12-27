#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Wallpaper Engine for Linux: one-line installer
#
#   curl -fsSL https://wpe.donsb.xyz/install | sh
#   curl -fsSL https://wpe.donsb.xyz/install | sh -s -- --uninstall
#
# What it does:
#   1. installs the Qt 6 libraries the app needs, with your package manager
#   2. downloads the latest GitHub release and checks its SHA-256
#   3. installs it, or builds the release source if the binary does not fit your system
#
# Source: https://github.com/donskyblock/WallpaperEngine-Linux/blob/main/site/public/install.sh

set -eu

REPO=donskyblock/WallpaperEngine-Linux
PREFIX=/usr/local
MODE=install
FORCE_SOURCE=0
TMP=

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    B=$(printf '\033[1m') D=$(printf '\033[2m') P=$(printf '\033[38;5;141m') G=$(printf '\033[32m') R=$(printf '\033[31m') N=$(printf '\033[0m')
else
    B='' D='' P='' G='' R='' N=''
fi

step() { printf '%s==>%s %s%s%s\n' "$P" "$N" "$B" "$1" "$N"; }
info() { printf '    %s%s%s\n' "$D" "$1" "$N"; }
die() { printf '%serror:%s %s\n' "$R" "$N" "$1" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
    cat <<'USAGE'
Installs Wallpaper Engine for Linux from the latest GitHub release.

  --source        build from the release source, even if the binary would work
  --prefix DIR    install somewhere other than /usr/local
  --uninstall     remove the app (your wallpapers and settings are kept)
  --help          show this text
USAGE
}

as_root() {
    if [ "$(id -u)" -eq 0 ]; then "$@"
    elif have sudo; then sudo "$@"
    elif have doas; then doas "$@"
    else die "this needs root. Install sudo or doas, or run the installer as root."
    fi
}

# Only use root for the copy when the target is not writable by this user.
into_prefix() {
    if [ -w "$PREFIX" ] && { [ ! -e "$PREFIX/bin" ] || [ -w "$PREFIX/bin" ]; }; then "$@"; else as_root "$@"; fi
}

fetch() { curl -fsSL --proto '=https' --retry 3 --connect-timeout 15 -o "$2" "$1"; }

package_owned() {
    if have pacman && pacman -Qo "$1" >/dev/null 2>&1; then return 0; fi
    if have dpkg && dpkg -S "$1" >/dev/null 2>&1; then return 0; fi
    if have rpm && rpm -qf "$1" >/dev/null 2>&1; then return 0; fi
    return 1
}

package_manager() {
    if have pacman; then echo pacman
    elif have dnf; then echo dnf
    elif have apt-get; then echo apt
    elif have zypper; then echo zypper
    else echo none
    fi
}

# $1 is "run" (what the binary needs) or "build" (what compiling needs on top).
packages() {
    case "$PM-$1" in
        pacman-run) echo "qt6-base qt6-declarative qt6-multimedia qt6-wayland layer-shell-qt libpulse hicolor-icon-theme" ;;
        pacman-build) echo "base-devel cmake ninja pkgconf qt6-shadertools libxcb" ;;
        dnf-run) echo "qt6-qtbase-gui qt6-qtdeclarative qt6-qtmultimedia qt6-qtwayland layer-shell-qt pulseaudio-utils hicolor-icon-theme" ;;
        dnf-build) echo "gcc-c++ cmake ninja-build pkgconf-pkg-config qt6-qtbase-devel qt6-qtdeclarative-devel qt6-qtmultimedia-devel qt6-qtshadertools-devel layer-shell-qt-devel libxcb-devel dbus-daemon" ;;
        apt-run) echo "libqt6quickcontrols2-6 libqt6multimedia6 qt6-wayland qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-dialogs qml6-module-qtquick-layouts qml6-module-qtquick-templates qml6-module-qtquick-window qml6-module-qtqml-workerscript qml6-module-qtmultimedia liblayershellqtinterface6 pulseaudio-utils hicolor-icon-theme" ;;
        apt-build) echo "g++ cmake ninja-build pkg-config qt6-base-dev qt6-declarative-dev qt6-multimedia-dev qt6-shadertools-dev liblayershellqtinterface-dev libxcb1-dev dbus-daemon" ;;
        zypper-run) echo "qt6-declarative-imports qt6-multimedia-imports qt6-wayland layer-shell-qt6 pulseaudio-utils hicolor-icon-theme" ;;
        zypper-build) echo "gcc-c++ cmake ninja pkgconf-pkg-config qt6-base-devel qt6-declarative-devel qt6-multimedia-devel qt6-shadertools-devel layer-shell-qt6-devel libxcb-devel dbus-1-daemon" ;;
    esac
}

install_packages() {
    info "$*"
    # stdin is the script itself under "curl | sh", so keep package managers away from it.
    case $PM in
        pacman) as_root pacman -S --needed --noconfirm "$@" </dev/null ||
            die "pacman failed. If packages were not found, update first with: sudo pacman -Syu" ;;
        dnf) as_root dnf install -y "$@" </dev/null || die "dnf could not install the packages above." ;;
        apt) as_root apt-get update -qq </dev/null || info "apt-get update reported a problem, carrying on"
             as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@" </dev/null ||
                 die "apt could not install the packages above. Ubuntu 25.04, Debian 13 or newer is needed." ;;
        zypper) as_root zypper --non-interactive install --no-recommends "$@" </dev/null || die "zypper could not install the packages above." ;;
    esac
}

need_supported_system() {
    [ "$(uname -s)" = Linux ] || die "this is a Linux app, and this is $(uname -s)."
    for tool in curl tar sha256sum sed grep mktemp; do have "$tool" || die "$tool is needed. Install it and run this again."; done
    if [ -e /etc/NIXOS ]; then die "NixOS keeps programs in the Nix store. Build from source instead: https://github.com/$REPO#-installation"; fi
    PM=$(package_manager)
    if [ -e /run/ostree-booted ]; then
        die "this is an image-based system, so the installer cannot add Qt packages. Layer them yourself: https://github.com/$REPO#-installation"
    fi
    [ "$PM" != none ] || die "no supported package manager (pacman, dnf, apt, zypper). Build from source: https://github.com/$REPO#-installation"
}

find_release() {
    fetch "https://api.github.com/repos/$REPO/releases/latest" "$TMP/release.json" ||
        die "could not reach GitHub, or its hourly limit was hit. Try again later."
    # Archive names carry the version. Release tags are free-form.
    urls=$(grep -o '"browser_download_url": *"[^"]*"' "$TMP/release.json" | sed 's/.*"\(https:[^"]*\)"$/\1/')
    SUMS_URL=$(printf '%s\n' "$urls" | grep -E '/wpe-linux-[0-9][0-9.]*-SHA256SUMS$' | head -n 1) || true
    [ -n "$SUMS_URL" ] || die "the latest release has no checksum file."
    BASE_URL=${SUMS_URL%/*}
    VERSION=${SUMS_URL##*/wpe-linux-}
    VERSION=${VERSION%-SHA256SUMS}
    BINARY="wpe-linux-$VERSION-linux-$(uname -m).tar.gz"
    SOURCE="wpe-linux-$VERSION-source.tar.gz"
    printf '%s\n' "$urls" | grep -qF "/$BINARY" || BINARY=
    fetch "$SUMS_URL" "$TMP/SHA256SUMS"
}

download() {
    fetch "$BASE_URL/$1" "$TMP/$1" || die "could not download $1."
    want=$(sed -n "s/^\([0-9a-f]\{64\}\)  $1\$/\1/p" "$TMP/SHA256SUMS")
    [ -n "$want" ] || die "$1 has no published checksum. Nothing was installed."
    printf '%s  %s\n' "$want" "$TMP/$1" | sha256sum -c >/dev/null 2>&1 || die "$1 does not match its checksum. Nothing was installed."
    info "$1, SHA-256 verified"
}

binary_fits() {
    for b in "$TMP/bin/usr/bin/wpe-linux" "$TMP/bin/usr/libexec/wpe-wallpaper-host" "$TMP/bin/usr/bin/wpectl"; do
        [ -x "$b" ] || return 1
        # Also catches "version `Qt_6.12' not found" and "GLIBC_2.43 not found".
        if ldd "$b" 2>&1 | grep -q 'not found'; then return 1; fi
    done
}

install_binary() {
    # The archive's service files point at /usr.
    if [ "$PREFIX" != /usr ]; then
        find "$TMP/bin/usr/share/dbus-1" "$TMP/bin/usr/lib/systemd" -name '*.service' -exec sed -i "s#/usr/bin/#$PREFIX/bin/#g" {} +
    fi
    step "Installing to $PREFIX"
    tar -C "$TMP/bin/usr" --owner=0 --group=0 -cf "$TMP/stage.tar" .
    into_prefix mkdir -p "$PREFIX"
    # --no-overwrite-dir leaves the mode and owner of existing directories alone.
    into_prefix tar -C "$PREFIX" --no-same-owner --no-overwrite-dir -xf "$TMP/stage.tar"
}

install_from_source() {
    step "Installing build tools"
    # shellcheck disable=SC2046 # one word per package is the point
    install_packages $(packages build)
    download "$SOURCE"
    mkdir "$TMP/src"
    tar -xzf "$TMP/$SOURCE" -C "$TMP/src" --strip-components=1
    step "Building $VERSION (a few minutes)"
    export WPE_BUILD_DIR="$TMP/build"
    if ! sh -c 'cd "$1" && bash ./build.sh -DCMAKE_INSTALL_PREFIX="$2"' sh "$TMP/src" "$PREFIX" </dev/null >"$TMP/build.log" 2>&1; then
        tail -n 25 "$TMP/build.log" >&2
        die "the build failed. Please report it with the lines above: https://github.com/$REPO/issues"
    fi
    step "Installing to $PREFIX"
    into_prefix cmake --install "$WPE_BUILD_DIR" >/dev/null
}

refresh_caches() {
    if have update-desktop-database; then into_prefix update-desktop-database -q "$PREFIX/share/applications" 2>/dev/null || true; fi
    if have gtk-update-icon-cache; then into_prefix gtk-update-icon-cache -qtf "$PREFIX/share/icons/hicolor" 2>/dev/null || true; fi
}

stop_app() {
    if have wpectl && have pgrep && pgrep -x wpe-linux >/dev/null 2>&1; then wpectl quit >/dev/null 2>&1 || true; fi
}

do_uninstall() {
    [ -e "$PREFIX/bin/wpe-linux" ] || die "nothing to remove in $PREFIX."
    if package_owned "$PREFIX/bin/wpe-linux"; then die "$PREFIX/bin/wpe-linux belongs to a distro package. Remove it with your package manager."; fi
    step "Removing Wallpaper Engine from $PREFIX"
    stop_app
    into_prefix rm -f "$PREFIX/bin/wpe-linux" "$PREFIX/bin/wpectl" "$PREFIX/libexec/wpe-wallpaper-host" \
        "$PREFIX/share/applications/wpe-linux.desktop" "$PREFIX/share/icons/hicolor/128x128/apps/wpe-linux.png" \
        "$PREFIX/share/dbus-1/services/org.wpelinux.WallpaperEngine.service" \
        "$PREFIX/lib/systemd/user/wpe-linux.service" "$PREFIX/lib64/systemd/user/wpe-linux.service" \
        "$PREFIX/share/doc/wpe-linux/LICENSE" "$PREFIX/share/doc/wpe-linux/NOTICE" "$PREFIX/share/doc/wpe-linux/README.md"
    if [ -d "$PREFIX/share/doc/wpe-linux" ]; then into_prefix rmdir "$PREFIX/share/doc/wpe-linux" 2>/dev/null || true; fi
    refresh_caches
    printf '\n%sRemoved.%s Wallpapers in ~/.local/share/wpe-linux and settings in ~/.config/wpe-linux were kept.\n' "$G" "$N"
}

do_install() {
    need_supported_system
    printf '\n%s%sWallpaper Engine for Linux%s\n\n' "$B" "$P" "$N"

    # Replace a copy unpacked into /usr rather than leaving two behind. Never touch a distro package.
    if [ "$PREFIX" = /usr/local ] && [ -e /usr/bin/wpe-linux ] && [ ! -e /usr/local/bin/wpe-linux ]; then
        if package_owned /usr/bin/wpe-linux; then die "wpe-linux is already installed by your distro. Update it with your package manager."; fi
        PREFIX=/usr
    fi

    step "Finding the latest release"
    find_release
    info "version $VERSION"

    step "Installing Qt 6 libraries with $PM"
    # shellcheck disable=SC2046
    install_packages $(packages run)

    use_source=$FORCE_SOURCE
    if [ "$use_source" -eq 0 ] && [ -z "$BINARY" ]; then
        info "no prebuilt binary for $(uname -m), building from source"
        use_source=1
    fi
    if [ "$use_source" -eq 0 ]; then
        step "Downloading"
        download "$BINARY"
        mkdir "$TMP/bin"
        tar -xzf "$TMP/$BINARY" -C "$TMP/bin"
        if ! binary_fits; then
            info "the prebuilt binary was made for different system libraries, building from source"
            use_source=1
        fi
    fi
    stop_app
    if [ "$use_source" -eq 1 ]; then install_from_source; else install_binary; fi
    refresh_caches

    if ! "$PREFIX/bin/wpe-linux" --version >/dev/null 2>&1 && ! QT_QPA_PLATFORM=offscreen "$PREFIX/bin/wpe-linux" --version >/dev/null 2>&1; then
        die "installed, but wpe-linux does not start. Please report it: https://github.com/$REPO/issues"
    fi

    printf '\n%sInstalled %s.%s Open "Wallpaper Engine" from your app menu, or run: %swpe-linux%s\n' "$G" "$VERSION" "$N" "$B" "$N"
    case ":$PATH:" in *":$PREFIX/bin:"*) ;; *) info "$PREFIX/bin is not in your PATH" ;; esac
    case "${XDG_CURRENT_DESKTOP:-}" in
        *GNOME*|*KDE*) info "One more step on GNOME and Plasma: install the wallpaper add-on in Settings > Components." ;;
    esac
    info "Terminal control: wpectl --help"
}

# Everything runs from here, so a download that stops halfway runs nothing.
main() {
    while [ $# -gt 0 ]; do
        case $1 in
            --source) FORCE_SOURCE=1 ;;
            --uninstall) MODE=uninstall ;;
            --prefix) [ $# -ge 2 ] || die "--prefix needs a directory"; PREFIX=${2%/}; shift ;;
            --prefix=*) PREFIX=${1#*=}; PREFIX=${PREFIX%/} ;;
            -h|--help) usage; exit 0 ;;
            *) usage >&2; die "unknown option: $1" ;;
        esac
        shift
    done
    case $PREFIX in /*) ;; *) die "--prefix needs an absolute path" ;; esac
    case $PREFIX in *[!A-Za-z0-9/._-]*) die "--prefix can only use letters, digits, and / . _ -" ;; esac
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/wpe-install.XXXXXXXX")
    trap 'rm -rf "$TMP"' EXIT
    trap 'exit 130' INT TERM
    if [ "$MODE" = uninstall ]; then do_uninstall; else do_install; fi
}

main "$@"
