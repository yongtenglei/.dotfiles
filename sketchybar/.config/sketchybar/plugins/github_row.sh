#!/bin/bash

# One popup row:
#   left click  -> open the thread in the browser
#   right click -> clear it (mark the thread read, row disappears, count drops)
# both mark the thread read, so the row disappears either way.
# No full rebuild on click: the row is hidden and the bell count decremented, so
# the rest of the popup stays usable.

# sketchybar runs scripts with a bare PATH
PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
ROWS="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/gh_rows.json"

ID=$(jq -r --arg n "$NAME" '.[$n].id // empty' "$ROWS" 2>/dev/null)
URL=$(jq -r --arg n "$NAME" '.[$n].url // empty' "$ROWS" 2>/dev/null)
[ -z "$ID" ] && exit 0
case "$URL" in ""|"-") URL="https://github.com/notifications" ;; esac

# hide the row right away so the popup stays responsive
sketchybar --set "$NAME" drawing=off

if [ "$BUTTON" != "right" ]; then
  case "$URL" in
    https://api.github.com/*)
      URL=$(gh api "$URL" 2>/dev/null | jq -r '.html_url // empty')
    ;;
  esac
  [ -n "$URL" ] && open "$URL" 2>/dev/null
fi
gh api -X PUT "notifications/threads/$ID" >/dev/null 2>&1

# decrement the bell locally instead of re-reading every notification
LEFT=$(sketchybar --query github.bell | jq -r '.label.value // empty')
case "$LEFT" in
  ''|*[!0-9]*) exit 0 ;;
esac
LEFT=$((LEFT - 1))
if [ "$LEFT" -le 0 ]; then
  sketchybar --set github.bell icon=􀋚 label="0"
else
  sketchybar --set github.bell label="$LEFT"
fi

exit 0
