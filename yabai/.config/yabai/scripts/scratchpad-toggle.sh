#!/bin/bash
# Usage: scratchpad-toggle.sh <scratchpad_label> <app_name>

LABEL="$1"
APP="$2"

if [ -z "$LABEL" ] || [ -z "$APP" ]; then
    echo "Usage: $0 <scratchpad_label> <app_name>"
    exit 1
fi

WINDOW=$(yabai -m query --windows 2>/dev/null | jq -r --arg label "$LABEL" '.[] | select(.scratchpad == $label)' 2>/dev/null)

if [ -z "$WINDOW" ]; then
    open -a "$APP"
else
    WID=$(echo "$WINDOW" | jq '.id')
    WSPACE=$(echo "$WINDOW" | jq '.space')
    CSPACE=$(yabai -m query --spaces --space 2>/dev/null | jq '.index')
    VISIBLE=$(echo "$WINDOW" | jq '."is-visible"')
    FOCUSED=$(echo "$WINDOW" | jq '."has-focus"')

    if [ "$VISIBLE" = "false" ]; then
        yabai -m window "$WID" --space mouse
        yabai -m window --focus "$WID"
    elif [ "$WSPACE" = "$CSPACE" ]; then
        if [ "$FOCUSED" = "true" ]; then
            osascript -e "tell application \"System Events\" to tell process \"$APP\" to set visible to false"
        else
            yabai -m window --focus "$WID"
        fi
    else
        yabai -m window "$WID" --space mouse
        yabai -m window --focus "$WID"
    fi
fi
