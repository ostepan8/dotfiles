#!/usr/bin/env bash
# Print the workspace that the LEFT or RIGHT external monitor shows right now.
# Helper for focus-external.sh and move-external.sh.
#
# Usage: external-target.sh <left|right>
#
# AeroSpace numbers monitors left to right, so the first external in
# `list-monitors` is the leftmost and the last is the rightmost. With one
# external, left and right both name it. With none, prints nothing and exits 1.
# We target the VISIBLE workspace, not a fixed number, so Alt+[ / Alt+] go to
# whatever you have open on that screen.

set -euo pipefail

AERO=/opt/homebrew/bin/aerospace
DIR="${1:-left}"

case "$DIR" in
    left|right) ;;
    *) echo "usage: $0 <left|right>" >&2; exit 2 ;;
esac

ids="$("$AERO" list-monitors --format '%{monitor-id}|%{monitor-name}' 2>/dev/null \
    | grep -iv 'built-in\|built in' \
    | awk -F'|' '{gsub(/ /, "", $1); print $1}')"

[ -n "$ids" ] || exit 1

if [ "$DIR" = left ]; then
    mon="$(printf '%s\n' "$ids" | head -1)"
else
    mon="$(printf '%s\n' "$ids" | tail -1)"
fi

ws="$("$AERO" list-workspaces --monitor "$mon" --visible 2>/dev/null | head -1)"
[ -n "$ws" ] || exit 1
printf '%s\n' "$ws"
