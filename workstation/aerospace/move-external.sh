#!/usr/bin/env bash
# Send the focused window to whatever workspace the LEFT or RIGHT external
# monitor shows now, then follow it. Same fallbacks as focus-external.sh:
# 1 external → that one, 0 externals → move-home.sh (laptop).
#
# Usage: move-external.sh <left|right>

set -euo pipefail

AERO=/opt/homebrew/bin/aerospace
DIR="${1:-left}"
HERE="$(cd "$(dirname "$0")" && pwd)"

if ! ws="$("$HERE/external-target.sh" "$DIR")"; then
    exec "$HERE/move-home.sh"
fi

"$AERO" move-node-to-workspace "$ws"
"$AERO" workspace "$ws"
"$AERO" move-mouse monitor-lazy-center
