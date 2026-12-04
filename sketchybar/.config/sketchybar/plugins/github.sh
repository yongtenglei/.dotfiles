#!/bin/bash

# GitHub notifications for the bar, with a scrollable popup:
#   fetch   -> pull notifications, cache them, update the bell
#   render  -> draw a window of the cache (offset .. offset+page)
#   scroll  -> move the window (driven by github_scroll.sh)
#   row     -> one notification (left: open, right: clear, handled by github_row.sh)
#
# sketchybar popups cannot scroll, so scrolling is implemented as a paged window
# over the cached list.

# sketchybar runs scripts with a bare PATH
PATH="/opt/homebrew/bin:$HOME/.local/bin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar"
RAW="$CACHE/gh_raw.json"
OFFSET_FILE="$CACHE/gh_offset"

mkdir -p "$CACHE"

source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

page_size() {
  [ -n "$PAGE_OVERRIDE" ] && { echo "$PAGE_OVERRIDE"; return; }
  # rows that fit between the menu bar and the bottom of the screen
  local h
  h=$(osascript -l JavaScript \
      -e 'ObjC.import("AppKit"); Math.round($.NSScreen.mainScreen.visibleFrame.size.height)' 2>/dev/null)
  [ -z "$h" ] && h=900
  local n=$(( (h - 120) / 47 ))
  [ "$n" -lt 6 ] && n=6
  [ "$n" -gt 32 ] && n=32
  echo "$n"
}

offset() {
  local o
  o=$(cat "$OFFSET_FILE" 2>/dev/null)
  case "$o" in ''|*[!0-9]*) o=0 ;; esac
  echo "$o"
}

bell() {
  local count=$1
  if [ "$count" = "0" ]; then
    sketchybar --set github.bell icon="$BELL" label="0"
  else
    sketchybar --set github.bell icon="$BELL_DOT" label="$count"
  fi
}

fetch() {
  gh api notifications > "$RAW" 2>/dev/null
  local count
  count=$(jq 'length' "$RAW" 2>/dev/null)
  if [ -z "$count" ]; then
    # gh failed (offline, auth, rate limit): a stale dot is worse than a plain bell
    sketchybar --set github.bell icon="$BELL" label=""
    return 0
  fi
  bell "$count"
  echo 0 > "$OFFSET_FILE"
  render
}

render() {
  local total count offset page shown args color icon row
  total=$(jq 'length' "$RAW" 2>/dev/null)
  case "$total" in ''|*[!0-9]*) return 0 ;; esac

  page=$(page_size)
  echo "$page" > "$CACHE/gh_page"
  offset=$(offset)
  [ "$offset" -gt $((total > 0 ? total - 1 : 0)) ] && offset=0
  [ "$offset" -lt 0 ] && offset=0

  printf '{\n' > "$CACHE/gh_rows.json"
  SEP=""
  args=(--remove '/github.notification\.*/')
  args+=(--set github.bell icon.color=$BLUE)

  # "↑ N more" hint when the window is not at the top
  if [ "$offset" -gt 0 ]; then
    args+=(--clone github.notification.prev github.template \
           --set github.notification.prev label="↑ $offset more" icon.drawing=off \
                 label.color=$GREY drawing=on position=popup.github.bell \
                 script="$CONFIG_DIR/plugins/github_scroll.sh" \
                 --subscribe github.notification.prev mouse.scrolled)
  fi

  shown=0
  while IFS=$'\t' read -r idx repo type title url id; do
    color=$WHITE
    icon=$GIT_COMMIT
    case "$type" in
      Issue)       color=$GREEN;   icon=$GIT_ISSUE ;;
      Discussion)  color=$WHITE;   icon=$GIT_DISCUSSION ;;
      PullRequest) color=$MAGENTA; icon=$GIT_PULL_REQUEST ;;
      Commit)      color=$WHITE;   icon=$GIT_COMMIT ;;
    esac
    echo "$title" | grep -qiE "(deprecat|break|broke)" && { color=$RED; args+=(--set github.bell icon.color=$color); }

    printf '%s"%s":{"id":"%s","url":"%s"}' "$SEP" "github.notification.$idx" \
      "$id" "$(printf '%s' "$url" | tr -d '"')" >> "$CACHE/gh_rows.json"
    SEP=","

    args+=(--clone "github.notification.$idx" github.template \
           --set "github.notification.$idx" \
                 label="$title  ✕" label.color=$LABEL_COLOR \
                 icon="$icon  $repo:" icon.color=$color icon.background.color=$color \
                 drawing=on position=popup.github.bell \
                 script="$CONFIG_DIR/plugins/github_row.sh" \
           --subscribe "github.notification.$idx" mouse.clicked mouse.scrolled)
    shown=$((shown + 1))
  done <<< "$(jq -r --argjson o "$offset" --argjson p "$page" \
      'def ne: if . == null or . == "" then "-" else . end;
       .[$o:$o+$p] | to_entries[] |
       [ (.key + $o), .value.repository.name, (.value.subject.type | ne),
         (.value.subject.title | ne), (.value.subject.latest_comment_url | ne), .value.id ] | @tsv' "$RAW")"

  # "↓ N more" hint
  if [ $((offset + shown)) -lt "$total" ]; then
    args+=(--clone github.notification.next github.template \
           --set github.notification.next label="↓ $((total - offset - shown)) more" icon.drawing=off \
                 label.color=$GREY drawing=on position=popup.github.bell \
                 script="$CONFIG_DIR/plugins/github_scroll.sh" \
                 --subscribe github.notification.next mouse.scrolled)
  fi

  printf '}\n' >> "$CACHE/gh_rows.json"

  sketchybar -m "${args[@]}" > /dev/null
}

case "$SENDER" in
  routine|forced) fetch ;;
  render)         render ;;
  mouse.entered)  sketchybar --set "$NAME" popup.drawing=on ;;
  mouse.exited)   sketchybar --set "$NAME" popup.drawing=off ;;
  mouse.exited.global) sketchybar --set "$NAME" popup.drawing=off ;;
  *)              render ;;
esac
