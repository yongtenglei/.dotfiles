#!/bin/bash

front_app=(
  icon.font="sketchybar-app-font:Regular:15.0"
  icon.color=$BLUE
  icon.padding_right=6
  label.font="$FONT:SemiBold:12.0"
  associated_display=active
  script="$PLUGIN_DIR/front_app.sh"
)

sketchybar --add item front_app left           \
           --set front_app "${front_app[@]}"   \
           --subscribe front_app front_app_switched

# The item starts blank after a reload; fill it without waiting for a switch
INFO=$(lsappinfo info -only name "$(lsappinfo front)" | sed -E 's/.*="(.*)"/\1/')
[ -n "$INFO" ] && CONFIG_DIR="$CONFIG_DIR" INFO="$INFO" NAME=front_app \
  bash "$PLUGIN_DIR/front_app.sh"
