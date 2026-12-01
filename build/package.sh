#!/usr/bin/env bash
#
# package.sh — assemble the compiled IceCat tree into a .deb.
#
#   build/package.sh
#
# Reads:  $BUILD_ROOT/obj/dist/bin, $BUILD_ROOT/version
# Writes: $BUILD_ROOT/dist/gnu-icecat_<version>_amd64.deb

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_ROOT="${BUILD_ROOT:-/mnt/fast-data/icecat-build}"
DIST="$BUILD_ROOT/dist"
PKG_DIR="$BUILD_ROOT/obj/dist"
STAGE="$BUILD_ROOT/stage"

die() { echo "FAIL: $*" >&2; exit 1; }

command -v strip >/dev/null || die "strip not found (binutils)"
command -v patchelf >/dev/null || die "patchelf not found"
[ -f "$BUILD_ROOT/version" ] || die "no $BUILD_ROOT/version — run build/build.sh source"
VERSION=$(cat "$BUILD_ROOT/version")
PKG_TAR=$(ls "$PKG_DIR"/icecat-*.tar.xz 2>/dev/null | head -n 1) \
    || die "no packaged browser in $PKG_DIR — run build/build.sh build"

rm -rf "$STAGE"
mkdir -p "$STAGE/DEBIAN" \
         "$STAGE/opt/icecat" \
         "$STAGE/usr/bin" \
         "$STAGE/usr/share/applications" \
         "$STAGE/usr/share/icons/hicolor/512x512/apps" \
         "$STAGE/usr/share/doc/gnu-icecat"

# --- payload ---------------------------------------------------------------
tmp=$(mktemp -d -p "$BUILD_ROOT")
tar -xJf "$PKG_TAR" -C "$tmp"
cp -a "$tmp/icecat/." "$STAGE/opt/icecat/"
rm -rf "$tmp"
# Release packaging strips symbols: the unstripped tree is 2.6 GB, almost all
# of it libxul.so debug info.
find "$STAGE/opt/icecat" -type f -size +100k -print0 \
    | while IFS= read -r -d '' f; do
        case "$(file -b "$f")" in
            ELF*)
                strip --strip-unneeded "$f" 2>/dev/null || true
                # Firefox resolves its sibling libs (libnss3.so, libmozsandbox.so…)
                # from $ORIGIN; upstream's build sets no RUNPATH here. A silent
                # failure here produces a deb that cannot load XPCOM, so it is
                # checked after the loop.
                patchelf --set-rpath '$ORIGIN' "$f" || die "patchelf failed on $f"
                ;;
        esac
      done
install -m 0755 "$REPO/build/debian/gnu-icecat.launcher" "$STAGE/usr/bin/gnu-icecat"
ln -s /opt/icecat/icecat "$STAGE/usr/bin/icecat"
install -m 0644 "$REPO/build/debian/gnu-icecat.desktop" \
    "$STAGE/usr/share/applications/gnu-icecat.desktop"
# Icon: gnuzilla's logo, plus the sizes the browser itself ships. (The old
# img/icecat.png is the README screenshot — never an icon.)
# The artwork logo is 650x650; hicolor requires the declared size to match.
icon_src="$REPO/img/icecat-logo.png"
if command -v convert >/dev/null 2>&1; then
    convert "$icon_src" -resize 512x512! "$STAGE/usr/share/icons/hicolor/512x512/apps/icecat.png"
    chmod 0644 "$STAGE/usr/share/icons/hicolor/512x512/apps/icecat.png"
else
    install -m 0644 "$icon_src" "$STAGE/usr/share/icons/hicolor/512x512/apps/icecat.png"
fi
readelf -d "$STAGE/opt/icecat/libxul.so" | grep -q '\$ORIGIN' \
    || die "libxul.so has no \$ORIGIN RUNPATH — the payload would not load XPCOM"
for sz in 16 32 48 64 128; do
    src="$STAGE/opt/icecat/browser/chrome/icons/default/default${sz}.png"
    if [ -f "$src" ]; then
        mkdir -p "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps"
        install -m 0644 "$src" "$STAGE/usr/share/icons/hicolor/${sz}x${sz}/apps/icecat.png"
    fi
done
install -m 0644 "$REPO/build/debian/copyright" "$STAGE/usr/share/doc/gnu-icecat/copyright"
gzip -9n -c "$REPO/build/debian/changelog" > "$STAGE/usr/share/doc/gnu-icecat/changelog.gz"
chmod 0644 "$STAGE/usr/share/doc/gnu-icecat/changelog.gz"

# --- control ---------------------------------------------------------------
INSTALLED_SIZE=$(( $(du -sk "$STAGE/opt" "$STAGE/usr" | awk '{s+=$1} END {print s}') ))
DEPENDS='libasound2 | libasound2t64, libatk1.0-0 | libatk1.0-0t64, libc6, libcairo-gobject2, libcairo2, libdbus-1-3, libfontconfig1, libfreetype6, libgcc-s1, libgdk-pixbuf-2.0-0 | libgdk-pixbuf2.0-0, libglib2.0-0 | libglib2.0-0t64, libgtk-3-0 | libgtk-3-0t64, libpango-1.0-0, libpangocairo-1.0-0, libstdc++6, libx11-6, libx11-xcb1, libxcb-shm0, libxcb1, libxcomposite1, libxcursor1, libxdamage1, libxext6, libxfixes3, libxi6, libxrandr2, libxrender1, wget, ca-certificates'

sed -e "s#@VERSION@#$VERSION#" \
    -e "s#@INSTALLED_SIZE@#$INSTALLED_SIZE#" \
    -e "s#@DEPENDS@#$DEPENDS#" \
    "$REPO/build/debian/control.in" > "$STAGE/DEBIAN/control"

# --- metadata --------------------------------------------------------------
( cd "$STAGE" \
  && find . -path ./DEBIAN -prune -o -type f -print0 \
     | sort -z | xargs -0 md5sum | sed 's|\./||' > DEBIAN/md5sums )

mkdir -p "$DIST"
DEB="$DIST/gnu-icecat_${VERSION}_amd64.deb"
dpkg-deb --root-owner-group -Zzstd --build "$STAGE" "$DEB" >/dev/null

echo "PASS: $DEB"
