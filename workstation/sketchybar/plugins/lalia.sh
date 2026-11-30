#!/usr/bin/env bash
# lalia: local voice typing (~/projects/lalia). Say "type …" and it types.
#
# lalia pushes its own live state to this item (hearing / thinking / typed N
# words) the moment it changes. This script only covers what lalia cannot
# report itself: whether it is running at all, and the click to start/stop it.
#
#   lalia.sh          → show "off" when lalia is not running
#   lalia.sh toggle   → start or stop lalia (a detached tmux session "lalia")
#
# Runs under the bar's launch agent, whose PATH lacks ~/.local/bin (uv) --
# hence the absolute paths.
TMUX_BIN=/opt/homebrew/bin/tmux
UV="$HOME/.local/bin/uv"
LALIA_DIR="$HOME/projects/lalia"
LOG="$HOME/.cache/lalia.log"
MIC_OFF=$(printf '\xf3\xb0\x8d\xad')  # nf-md-microphone_off (UTF-8 bytes: bash 3.2 has no \\U)
MIC=$(printf '\xf3\xb0\x8d\xac')  # nf-md-microphone

running() { "$TMUX_BIN" has-session -t lalia 2>/dev/null; }

if [ "${1:-}" = "toggle" ]; then
    if running; then
        "$TMUX_BIN" kill-session -t lalia
    elif [ -d "$LALIA_DIR" ]; then
        mkdir -p "$HOME/.cache"
        "$TMUX_BIN" new-session -d -s lalia -c "$LALIA_DIR" \
            "'$UV' run lalia -v run 2>&1 | tee '$LOG'"
        sketchybar --set "$NAME" icon="$MIC" icon.color=0xffeed49f label="starting"
        exit 0
    fi
fi

if ! running; then
    sketchybar --set "$NAME" icon="$MIC_OFF" icon.color=0xff6e738d label="off"
elif [ "$SENDER" != "routine" ] || ! sketchybar --query "$NAME" | grep -q '"value": "[^(]'; then
    # Running, but the item is blank: a bar reload wiped what lalia pushed, and
    # lalia only pushes on a change. Show the idle look until it next speaks.
    sketchybar --set "$NAME" icon="$MIC" icon.color=0xffcad3f5 label="lalia"
fi
