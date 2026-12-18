#!/usr/bin/env bash
# Focus whatever workspace the LEFT or RIGHT external monitor shows now.
#
# Usage: focus-external.sh <left|right>
#
#   2+ externals — left → leftmost external, right → rightmost external
#   1 external   — both args → the one external
#   0 externals  — fall back to focus-home.sh (laptop)
#
# Pairs with move-external.sh. external-target.sh picks the workspace.

set -euo pipefail

AERO=/opt/homebrew/bin/aerospace
DIR="${1:-left}"
HERE="$(cd "$(dirname "$0")" && pwd)"

if ! ws="$("$HERE/external-target.sh" "$DIR")"; then
    exec "$HERE/focus-home.sh"
fi

"$AERO" workspace "$ws"
"$AERO" move-mouse monitor-lazy-center
