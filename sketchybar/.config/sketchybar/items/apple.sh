#!/bin/bash

POPUP_OFF='sketchybar --set apple.logo popup.drawing=off'
POPUP_CLICK_SCRIPT='sketchybar --set $NAME popup.drawing=toggle'

apple_logo=(
  icon=$APPLE
  icon.font="$SYMBOL_FONT:Black:16.0"
  icon.color=$GREEN
  padding_right=12
  label.drawing=off
  click_script="$POPUP_CLICK_SCRIPT"
  popup.height=35
  script="$PLUGIN_DIR/logo.sh"
  update_freq=300
  updates=on
)

apple_prefs=(
  icon=$PREFERENCES
  label="Preferences"
  click_script="open -a 'System Preferences'; $POPUP_OFF"
)

apple_activity=(
  icon=$ACTIVITY
  label="Activity"
  click_script="open -a 'Activity Monitor'; $POPUP_OFF"
)

apple_lock=(
  icon=$LOCK
  label="Lock Screen"
  click_script="pmset displaysleepnow; $POPUP_OFF"
)

sketchybar --add item apple.logo left                  \
           --set apple.logo "${apple_logo[@]}"         \
                                                       \
           --add item apple.prefs popup.apple.logo     \
           --set apple.prefs "${apple_prefs[@]}"       \
                                                       \
           --add item apple.activity popup.apple.logo  \
           --set apple.activity "${apple_activity[@]}" \
                                                       \
           --add item apple.lock popup.apple.logo      \
           --set apple.lock "${apple_lock[@]}"

# one popup row per logo in the rotation pool (glyphs come from icons.sh)
logo_option() {
  local key=$1 label=$2 glyph=$3 font
  if [ "$key" = "apple" ]; then
    font="$SYMBOL_FONT:Black:13.0"
  else
    font="$FONT:Bold:13.0"
  fi
  sketchybar --add item "apple.opt.$key" popup.apple.logo \
             --set "apple.opt.$key" icon="$glyph"          \
                                    icon.font="$font"      \
                                    label="$label"         \
                                    click_script="$PLUGIN_DIR/logo.sh $key"
}

logo_option apple  "Apple"     "$APPLE"
logo_option linux  "Linux"     "$LINUX"
logo_option arch   "Arch"      "$ARCH"
logo_option debian "Debian"    "$DEBIAN"
logo_option ubuntu "Ubuntu"    "$UBUNTU"
logo_option nixos  "NixOS"     "$NIXOS"
logo_option fedora "Fedora"    "$FEDORA"
logo_option gentoo "Gentoo"    "$GENTOO"
logo_option raspi  "Raspberry" "$RASPI"

# apply the saved logo and mark it in the popup
"$PLUGIN_DIR/logo.sh"
