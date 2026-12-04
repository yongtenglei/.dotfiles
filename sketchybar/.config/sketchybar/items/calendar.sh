#!/bin/bash

calendar=(
  icon=cal
  icon.font="$FONT:SemiBold:11.0"
  icon.color=$GREY
  icon.padding_right=4
  label.width=44
  label.align=right
  label.font="$FONT:Bold:13.0"
  padding_left=12
  update_freq=30
  script="$PLUGIN_DIR/calendar.sh"
  click_script="$PLUGIN_DIR/zen.sh"
)

sketchybar --add item calendar right       \
           --set calendar "${calendar[@]}" \
           --subscribe calendar system_woke
