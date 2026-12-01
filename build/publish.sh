#!/usr/bin/env bash
#
# publish.sh — upload the built deb and its checksum as a GitHub release.
#
#   build/publish.sh
#
# Requires the `tmiland` token in ~/.credentials/.ghtoken (authorised by the
# repo owner for this repository; tmiland-labs has pull-only access).

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_ROOT="${BUILD_ROOT:-/mnt/fast-data/icecat-build}"
GH_REPO="tmiland/GNU-IceCat"
REF="65f2436c426d829bf72c5f2fe51a13c7cff5c219"

die() { echo "FAIL: $*" >&2; exit 1; }

VERSION=$(cat "$BUILD_ROOT/version") || die "no $BUILD_ROOT/version"
DEB="$BUILD_ROOT/dist/gnu-icecat_${VERSION}_amd64.deb"
[ -f "$DEB" ] || die "no $DEB — run build/package.sh"

ASSET="gnu-icecat-${VERSION}-linux-amd64.deb"
cp -f "$DEB" "$BUILD_ROOT/dist/$ASSET"
( cd "$BUILD_ROOT/dist" && sha256sum "$ASSET" > "$ASSET.sha256" )
SUM=$(cut -d' ' -f1 "$BUILD_ROOT/dist/$ASSET.sha256")

NOTES="$BUILD_ROOT/dist/release-notes.md"
cat > "$NOTES" <<EOF
GNU IceCat \`$VERSION\`, built from source — Debian/Ubuntu amd64.

## Provenance (GPL corresponding source)

- gnuzilla tree: https://cgit.git.savannah.gnu.org/cgit/gnuzilla.git/commit/?id=$REF
- Firefox ESR source archive patched by \`makeicecat\`:
  https://ftp.mozilla.org/pub/firefox/releases/153.8.0esr/source/firefox-153.8.0esr.source.tar.xz
- Build base: Debian 12 (glibc 2.36 floor), \`build/mozconfig\` at the same commit
- Rebuild: \`build/build.sh all && build/package.sh\`

## Checksum

\`$SUM\`  \`$ASSET\`

## Install

\`\`\`
sudo apt install ./$ASSET
\`\`\`

Or use the apt repo, which serves this same release (install stub):
https://deb.tmiland.com — \`sudo apt install gnu-icecat\`
EOF

export GH_TOKEN=$(cat ~/.credentials/.ghtoken)
if gh release view "v$VERSION" --repo "$GH_REPO" >/dev/null 2>&1; then
    # Re-run: replace the assets and notes in place (e.g. after a packaging fix).
    gh release upload "v$VERSION" \
        "$BUILD_ROOT/dist/$ASSET" "$BUILD_ROOT/dist/$ASSET.sha256" \
        --repo "$GH_REPO" --clobber
    gh release edit "v$VERSION" --repo "$GH_REPO" --notes-file "$NOTES"
else
    gh release create "v$VERSION" \
        "$BUILD_ROOT/dist/$ASSET" "$BUILD_ROOT/dist/$ASSET.sha256" \
        --repo "$GH_REPO" \
        --title "GNU IceCat $VERSION" \
        --notes-file "$NOTES"
fi
