#!/usr/bin/env bash
#
# test-install.sh — install the built deb in a clean container and prove the
# browser starts and renders a page.
#
#   build/test-install.sh <image> <deb>

set -euo pipefail

img="${1:?usage: $0 <image> <deb>}"
deb="${2:?usage: $0 <image> <deb>}"
[ -f "$deb" ] || { echo "FAIL: $deb not found" >&2; exit 1; }
deb=$(realpath "$deb")
name=$(basename "$deb")
dir=$(dirname "$deb")

docker run --rm -v "$dir:/debs:ro" "$img" bash -c '
    set -eo pipefail
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends /debs/'"$name"' >/dev/null
    test -x /usr/bin/gnu-icecat || { echo "FAIL: /usr/bin/gnu-icecat missing"; exit 1; }
    gnu-icecat --version | grep -q "153.8.0" || { echo "FAIL: --version"; exit 1; }
    dpkg -V gnu-icecat || { echo "FAIL: dpkg -V reports modified files"; exit 1; }
    # --dump-dom hangs in this container; a headless screenshot exits cleanly
    # and proves libxul, the renderer and the runtime libs all loaded.
    timeout 120 gnu-icecat --headless --screenshot /tmp/shot.png "data:text/html,<h1>ok</h1>" \
        || { echo "FAIL: headless render"; exit 1; }
    [ -s /tmp/shot.png ] || { echo "FAIL: empty screenshot"; exit 1; }
    test -x /opt/icecat/icecat || { echo "FAIL: payload missing"; exit 1; }
'
echo "PASS: $img"
