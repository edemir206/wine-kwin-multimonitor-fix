#!/usr/bin/env bash
# Copy an existing Wine 11.0 to ~/.local/opt/wine-kwin-fix and put the patched libraries in the copy.
# The original Wine and your prefixes are not changed. No root needed.
#   WINE_BASE=/opt/wine-stable   Wine 11.0 to copy (WineHQ package layout)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
BASE="${WINE_BASE:-/opt/wine-stable}"; DEST="$HOME/.local/opt/wine-kwin-fix"; LIB=lib/wine/x86_64-unix
die() { echo "install: $*" >&2; exit 1; }

for f in win32u.so winex11.so; do [ -f "build/out/$f" ] || die "build/out/$f not found, run ./build.sh first"; done
case "$(readlink -f "$BASE")" in /|/usr|/usr/local) die "$BASE is shared with other programs; use a self-contained Wine such as WineHQ's /opt/wine-stable";; esac
for f in bin/wine $LIB/win32u.so $LIB/winex11.so; do [ -e "$BASE/$f" ] || die "$BASE/$f not found, set WINE_BASE"; done
V="$("$BASE/bin/wine" --version)"; [ "$V" = wine-11.0 ] || die "$BASE is $V, the libraries only work with wine-11.0"
for c in xrandr kreadconfig6 python3; do command -v $c >/dev/null || die "missing command: $c"; done
python3 -c 'from gi.repository import Gio' 2>/dev/null || die "missing PyGObject (python3-gi)"
for e in /proc/[0-9]*/exe; do
    case "$(readlink "$e" 2>/dev/null || true)" in "$DEST"/*) die "close the programs running with $DEST first";; esac
done

mkdir -p "$HOME/.local/opt" "$HOME/.local/bin"
TMP="$(mktemp -d "$HOME/.local/opt/.wine-kwin-fix.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
echo "Copying $BASE (about 1.5 GB)..."
cp -r --preserve=mode,links,timestamps --reflink=auto "$BASE" "$TMP/new"
for f in win32u.so winex11.so; do
    mv "$TMP/new/$LIB/$f" "$TMP/new/$LIB/$f.orig"; install -m644 "build/out/$f" "$TMP/new/$LIB/$f"
done
install -m755 scripts/kwin-workareas.py "$TMP/new/kwin-workareas.py"
"$TMP/new/bin/wine" --version >/dev/null
[ ! -e "$DEST" ] || mv "$DEST" "$TMP/old"
mv "$TMP/new" "$DEST"
install -m755 scripts/wine-kwin "$HOME/.local/bin/wine-kwin"
echo "Installed. Run your program with: wine-kwin program.exe"
