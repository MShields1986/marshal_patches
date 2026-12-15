#!/bin/sh
# Make a patched copy of Marshal from the upstream zip file.
# usage: ./apply_patches.sh <unravel.zip> <output directory>
# To use a different release of the zip file, set ALLOW_OTHER_ZIP=1.
set -eu

ZIP_SHA256=3649d24213d9231606e19be3488192be5663654a2503b4a363dfbb3a8ab5b901
RESULT_TREE=c4115bee8e2cacfe34df35d93821fece377c3267

[ $# -eq 2 ] || { echo "usage: $0 <unravel.zip> <output directory>" >&2; exit 2; }
PATCHES=$(cd "$(dirname "$0")" && pwd)/patches
[ -f "$1" ] || { echo "error: cannot find $1" >&2; exit 1; }
ZIP=$(realpath "$1")
OUT=$2
[ ! -e "$OUT" ] || { echo "error: $OUT exists" >&2; exit 1; }

# The patches are for one specific release.
SAME_ZIP=1
if [ "$(sha256sum "$ZIP" | cut -d' ' -f1)" != "$ZIP_SHA256" ]; then
    SAME_ZIP=0
    echo "warning: this zip file is not the release that the patches are for" >&2
    if [ "${ALLOW_OTHER_ZIP:-0}" != 1 ]; then
        echo "error: set ALLOW_OTHER_ZIP=1 to continue" >&2
        exit 1
    fi
fi

mkdir -p "$OUT"
unzip -q "$ZIP" -d "$OUT"
cd "$OUT"
# RESULT_TREE is a SHA-1 hash, thus the repository must use SHA-1.
git init -q --object-format=sha1

# Keep the CRLF line endings, and do not use the git settings of the user for hooks or signatures.
g() {
    git -c core.autocrlf=false -c core.safecrlf=false -c core.hooksPath=/dev/null \
        -c commit.gpgSign=false -c user.name=marshal_patches -c user.email=marshal_patches@localhost "$@"
}
g add -A
g commit -q -m "Import unravel.zip"
g tag upstream
g am -q --keep-cr --whitespace=nowarn "$PATCHES"/*.patch

# Compare the result with the tested source tree.
if [ "$SAME_ZIP" = 1 ] && [ "$(git rev-parse 'HEAD^{tree}')" != "$RESULT_TREE" ]; then
    echo "error: the result is not the same as the tested source tree" >&2
    exit 1
fi
echo "The patched source is in $(pwd)"
