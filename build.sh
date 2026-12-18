#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$ROOT"
mkdir -p dist
build_one() {
    scheme="$1"
    rm -f packages/*.deb
    chmod 0755 layout/DEBIAN/preinst
    make clean
    make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME="$scheme"
    python3 - "$scheme" <<'PY'
from pathlib import Path
import shutil, sys
scheme = sys.argv[1]
debs = sorted(Path("packages").glob("*.deb"))
if len(debs) != 1:
    raise SystemExit(f"Expected one {scheme} deb, found: {[str(p) for p in debs]}")
out = Path("dist") / f"PicsewCC-{scheme}.deb"
shutil.copy2(debs[0], out)
print(f"Created {out}")
PY
}
build_one rootless
build_one roothide
