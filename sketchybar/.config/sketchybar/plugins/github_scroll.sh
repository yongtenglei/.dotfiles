#!/bin/bash

# Scroll handler for the GitHub notification popup: sketchybar popups do not
# scroll, so a scroll step just moves the visible window and re-renders it.

# sketchybar runs scripts with a bare PATH
PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
RAW="$CACHE/gh_raw.json"
OFFSET_FILE="$CACHE/gh_offset"

[ -f "$RAW" ] || exit 0

DELTA="${SCROLL_DELTA:-0}"
TOTAL=$(jq 'length' "$RAW" 2>/dev/null)
case "$TOTAL" in ''|*[!0-9]*) exit 0 ;; esac

PAGE=$(cat "$CACHE/gh_page" 2>/dev/null)
case "$PAGE" in ''|*[!0-9]*) PAGE=0 ;; esac
[ "$PAGE" -gt 0 ] && [ "$TOTAL" -le "$PAGE" ] && exit 0   # everything fits, nothing to scroll

OFFSET=$(cat "$OFFSET_FILE" 2>/dev/null)
case "$OFFSET" in ''|*[!0-9]*) OFFSET=0 ;; esac

# scroll up (delta > 0) shows earlier notifications
if [ "$DELTA" -gt 0 ] 2>/dev/null; then
  OFFSET=$((OFFSET - 1))
else
  OFFSET=$((OFFSET + 1))
fi
[ "$OFFSET" -lt 0 ] && OFFSET=0
# keep at least one row on screen
MAX=$((TOTAL - 1))
[ "$MAX" -lt 0 ] && MAX=0
[ "$OFFSET" -gt "$MAX" ] && OFFSET=$MAX

echo "$OFFSET" > "$OFFSET_FILE"

# rebuild only the popup content, leave the drawing state alone
SENDER=render NAME=github.bell CONFIG_DIR="$CONFIG_DIR" \
  "$CONFIG_DIR/plugins/github.sh" >/dev/null 2>&1

exit 0
