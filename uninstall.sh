#!/usr/bin/env bash
# Remove the patched copy of Wine and the launcher. Prefixes and the original Wine are not touched.
set -euo pipefail
DEST="$HOME/.local/opt/wine-kwin-fix"
for e in /proc/[0-9]*/exe; do
    case "$(readlink "$e" 2>/dev/null || true)" in "$DEST"/*) echo "Close the programs running with $DEST first." >&2; exit 1;; esac
done
rm -rf "$DEST"; rm -f "$HOME/.local/bin/wine-kwin"
echo "Removed."
