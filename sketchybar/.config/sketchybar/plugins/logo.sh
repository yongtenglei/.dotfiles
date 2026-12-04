#!/bin/bash

# The leftmost logo rotates through a fixed pool every 5 minutes (the item's
# update_freq fires SENDER=routine) and can be pinned by hand:
#   logo.sh apple|linux|arch|debian|ubuntu|nixos|fedora|gentoo|raspi
# Running it without arguments just re-applies the saved logo (config load).

STATE="${XDG_CACHE_HOME:-$HOME/.cache}/sketchybar/logo"

# sketchybar lives in /opt/homebrew/bin; scripts are also run from bare shells
PATH="/opt/homebrew/bin:/opt/homebrew/opt/sketchybar/bin:$PATH"

# Sane fallbacks so the script also works when run from a normal shell
CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
: "${FONT:=Maple Mono NF CN}"
: "${SYMBOL_FONT:=SF Pro}"

source "$CONFIG_DIR/icons.sh"
source "$CONFIG_DIR/colors.sh"

POOL="apple linux arch debian ubuntu nixos fedora gentoo raspi"

glyph_for() {
  case "$1" in
    apple)  echo "$APPLE"  ;;
    linux)  echo "$LINUX"  ;;
    arch)   echo "$ARCH"   ;;
    debian) echo "$DEBIAN" ;;
    ubuntu) echo "$UBUNTU" ;;
    nixos)  echo "$NIXOS"  ;;
    fedora) echo "$FEDORA" ;;
    gentoo) echo "$GENTOO" ;;
    raspi)  echo "$RASPI"  ;;
  esac
}

apply() {
  if [ "$1" = "apple" ]; then
    sketchybar --set apple.logo icon="$APPLE" icon.font="$SYMBOL_FONT:Black:16.0" icon.y_offset=0
  else
    sketchybar --set apple.logo icon="$(glyph_for "$1")" icon.font="$FONT:Bold:16.5" icon.y_offset=0
  fi

  # radio marks: the active logo is blue in the popup
  for k in $POOL; do
    [ "$k" = "$1" ] && color=$BLUE || color=$GREY
    sketchybar --set "apple.opt.$k" icon.color="$color"
  done
}

# explicit pick
case "$1" in
  apple|linux|arch|debian|ubuntu|nixos|fedora|gentoo|raspi)
    mkdir -p "$(dirname "$STATE")"
    printf '%s\n' "$1" > "$STATE"
  ;;
esac

# rotate on the 5 minute tick
if [ "$SENDER" = "routine" ]; then
  CUR=$(cat "$STATE" 2>/dev/null)
  case " $POOL " in
    *" $CUR "*) : ;;
    *) CUR=apple ;;
  esac
  NEXT=""
  PREV=""
  for k in $POOL; do
    [ "$PREV" = "$CUR" ] && NEXT=$k
    PREV=$k
  done
  [ -z "$NEXT" ] && NEXT=${POOL%% *}
  mkdir -p "$(dirname "$STATE")"
  printf '%s\n' "$NEXT" > "$STATE"
fi

CURRENT=$(cat "$STATE" 2>/dev/null)
case " $POOL " in
  *" $CURRENT "*) : ;;
  *) CURRENT=apple ;;
esac

apply "$CURRENT"

# close the popup only when the user picked something
[ -n "$1" ] && sketchybar --set apple.logo popup.drawing=off

exit 0
