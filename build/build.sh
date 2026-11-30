#!/usr/bin/env bash
#
# build.sh — build GNU IceCat from the gnuzilla source tree.
#
#   build/build.sh image    build the debian:12 container image
#   build/build.sh source   run makeicecat, produce output/icecat-<ver>.tar.bz2
#   build/build.sh all      image + source (compile/package arrive in later tasks)
#
# Environment:
#   BUILD_ROOT     scratch dir (default /mnt/fast-data/icecat-build)
#   GNuzilla_REF   gnuzilla commit to build (default: the pinned ESR 153.8 commit)

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_ROOT="${BUILD_ROOT:-/mnt/fast-data/icecat-build}"
REF="${GNuzilla_REF:-65f2436c426d829bf72c5f2fe51a13c7cff5c219}"
IMAGE=gnu-icecat-build:bookworm
CACHE="$BUILD_ROOT/gnuzilla"

die() { echo "FAIL: $*" >&2; exit 1; }

preflight() {
    [ -d "$BUILD_ROOT" ] || die "$BUILD_ROOT does not exist; create it with:
  sudo install -d -o $(id -un) -g "$(id -gn)" $BUILD_ROOT"
    local avail
    avail=$(df -Pk "$BUILD_ROOT" | awk 'NR==2 {print $4}')
    [ "$avail" -ge $((40 * 1024 * 1024)) ] \
        || die "need 40 GB free under $BUILD_ROOT, have $((avail / 1024 / 1024)) GB"
    command -v docker >/dev/null || die "docker not found"
    docker info >/dev/null 2>&1 || die "docker daemon not reachable"
}

build_image() {
    docker build -q -t "$IMAGE" "$REPO/build" >/dev/null
    echo "PASS: image $IMAGE"
}

stage_source() {
    mkdir -p "$CACHE"
    docker run --rm -u "$(id -u):$(id -g)" -v "$BUILD_ROOT:/build" "$IMAGE" bash -c '
        set -euo pipefail
        if [ ! -d /build/gnuzilla/.git ]; then
            git clone -q https://git.savannah.gnu.org/git/gnuzilla.git /build/gnuzilla
        fi
        git -C /build/gnuzilla fetch -q origin
        git -C /build/gnuzilla checkout -q '"$REF"'
        cd /build/gnuzilla
        # makeicecat is not re-runnable: a stale l10n checkout or source dir
        # makes its git checkout / mv steps fail. Keep the cached sourceball.
        rm -rf output/l10n output/icecat-* output/compare-locales
        ./makeicecat
    '
    local tb
    tb=$(ls "$CACHE"/output/icecat-*.tar.bz2 2>/dev/null | head -n 1) \
        || die "makeicecat produced no tarball under $CACHE/output"
    [ -n "$tb" ] || die "makeicecat produced no tarball under $CACHE/output"
    local version
    version=$(basename "$tb" .tar.bz2)
    version=${version#icecat-}
    printf '%s\n' "$version" > "$BUILD_ROOT/version"
    echo "PASS: $version"
}

usage() {
    echo "usage: $0 {image|source|all}" >&2
    exit 2
}

case "${1:-}" in
    image)  preflight; build_image ;;
    source) preflight; [ -n "$(docker images -q "$IMAGE")" ] || build_image; stage_source ;;
    all)    preflight; build_image; stage_source ;;
    *)      usage ;;
esac
