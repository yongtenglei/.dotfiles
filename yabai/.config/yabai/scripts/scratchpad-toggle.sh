#!/bin/bash
# Usage: scratchpad-toggle.sh <scratchpad_label> <bundle_id> <app_name>
#
# The windows are sticky (see yabairc), so unhiding one shows up on the current
# space instead of pulling the view to the space it was last left on. That keeps
# both directions instant: app hide / open, no space or minimize animation.

LABEL="$1"
BUNDLE="$2"
APP="$3"

if [ -z "$LABEL" ] || [ -z "$BUNDLE" ] || [ -z "$APP" ]; then
    echo "Usage: $0 <scratchpad_label> <bundle_id> <app_name>"
    exit 1
fi

# yabai loses scratchpad labels on restart, so fall back to the app name
WINDOW=$(yabai -m query --windows 2>/dev/null | jq -r --arg label "$LABEL" --arg app "$APP" '[.[] | select(.scratchpad == $label or .app == $app)] | sort_by(."is-hidden") | first // empty' 2>/dev/null)

if [ -n "$WINDOW" ] && [ "$(echo "$WINDOW" | jq '."has-focus"')" = "true" ]; then
    osascript -e "tell application \"System Events\" to tell (first application process whose bundle identifier is \"$BUNDLE\") to set visible to false"
else
    open -b "$BUNDLE"
fi
