#!/usr/bin/env bash
CPU=$(top -l 2 -n 0 -s 1 | grep "CPU usage" | tail -1 | awk -F': ' '{print $2}' | awk '{print int($1 + $3)}')
if [ "$CPU" -gt 70 ]; then COLOR=0xffcc241d
elif [ "$CPU" -gt 40 ]; then COLOR=0xffd79921
else COLOR=0xff689d6a
fi
sketchybar --set "$NAME" icon="󰻠" icon.color="$COLOR" icon.font="JetBrainsMono Nerd Font:Regular:15.0" label="${CPU}%"
