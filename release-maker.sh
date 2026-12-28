#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s [-v VERSION] [output directory]\n' "${0##*/}"
    printf '  -v, --version VERSION   e.g. 0.3.1 or 0.4.0-beta.1 (default: from CMakeLists.txt)\n'
}

die() {
    printf 'Error: %s\n' "$1" >&2
    exit "${2:-1}"
}

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

requested=
output=
while (( $# )); do
    case $1 in
        -h|--help) usage; exit 0 ;;
        -v|--version)
            [[ -n ${2:-} ]] || die "$1 needs a value" 2
            requested=$2
            shift 2
            ;;
        --version=*)
            requested=${1#*=}
            [[ -n $requested ]] || die "--version needs a value" 2
            shift
            ;;
        -*) usage >&2; die "unknown option: $1" 2 ;;
        *)
            [[ -z $output ]] || die "only one output directory allowed" 2
            output=$1
            shift
            ;;
    esac
done

# CMake only takes numeric versions; a suffix like -beta.1 is kept for file names
numeric=
if [[ -n $requested ]]; then
    requested=${requested#v}
    [[ $requested =~ ^([0-9]+(\.[0-9]+){0,3})(-[0-9A-Za-z.]+)?$ ]] ||
        die "invalid version: $requested" 2
    numeric=${BASH_REMATCH[1]}
fi

output=${output:-"$root/release"}
mkdir -p -- "$output"
output=$(cd -- "$output" && pwd)
work=$(mktemp -d "$output/.release.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT

# Work on a copy of the sources so the version change never touches your checkout
files=(.gitignore build.sh install.sh release-maker.sh CHANGELOG.md CMakeLists.txt CONTRIBUTING.md
    LICENSE NOTICE README.md catalog data docs examples extensions src tests tools)
src="$work/src"
mkdir -- "$src"
tar -C "$root" --exclude=__pycache__ -cf - "${files[@]}" | tar -C "$src" -xf -

if [[ -n $numeric ]]; then
    WPE_NEW_VERSION=$numeric perl -0pi -e \
        's/^([ \t]*project\s*\([^)]*?\bVERSION\s+)[0-9.]+/$1$ENV{WPE_NEW_VERSION}/mi' \
        "$src/CMakeLists.txt"
fi

# Pack the source before building, so build output can't end up in it
tar -czf "$work/source.tar.gz" -C "$src" --owner=0 --group=0 \
    --transform "flags=r;s,^,@PREFIX@/," "${files[@]}"

export WPE_BUILD_DIR="$work/build"
"$src/build.sh" -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_INSTALL_LIBDIR=lib -DWPE_REQUIRE_LAYER_SHELL=ON
ctest --test-dir "$WPE_BUILD_DIR" --output-on-failure
DESTDIR="$work/stage" "$src/install.sh"

built=$(sed -n 's/^CMAKE_PROJECT_VERSION:STATIC=//p' "$WPE_BUILD_DIR/CMakeCache.txt")
: "${built:?CMake project version missing}"
if [[ -n $numeric && $built != "$numeric" ]]; then
    die "asked for $numeric but CMake built $built (check project() in CMakeLists.txt)"
fi

version=${requested:-$built}
name="wpe-linux-$version"
source_archive="$name-source.tar.gz"
binary_archive="$name-linux-$(uname -m).tar.gz"

# Now that the version is known, give the source archive its top-level folder name
mkdir -- "$work/repack"
tar -C "$work/repack" -xzf "$work/source.tar.gz"
mv -- "$work/repack/@PREFIX@" "$work/repack/$name"
tar -czf "$work/$source_archive" --owner=0 --group=0 -C "$work/repack" "$name"

install -Dm644 "$src/LICENSE" "$work/stage/usr/share/doc/wpe-linux/LICENSE"
install -m644 "$src/NOTICE" "$src/README.md" "$work/stage/usr/share/doc/wpe-linux/"
tar -czf "$work/$binary_archive" --owner=0 --group=0 -C "$work/stage" usr

(
    cd -- "$work"
    sha256sum "$binary_archive" "$source_archive" > "$name-SHA256SUMS"
)

# Release notes: this version's part of the changelog
awk -v v="$version" '/^## /{on=($2==v)} on' "$src/CHANGELOG.md" > "$work/$name-notes.md"
[[ -s $work/$name-notes.md ]] || printf 'Note: CHANGELOG.md has no section for %s\n' "$version" >&2
mv -- "$work/$name-notes.md" "$work/$binary_archive" "$work/$source_archive" "$work/$name-SHA256SUMS" "$output/"
printf 'Release %s written to %s\n' "$version" "$output"