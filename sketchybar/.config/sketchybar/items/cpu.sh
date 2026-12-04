#!/bin/bash

# Right group grows leftwards: items added later end up further left.
# Visual order, left to right: top-process | graph | cpu | mem | swap
#
# Each metric is one item with the glyph stacked above the value. SketchyBar
# lays icon and label out left to right, so the label is pulled back with a
# negative padding and the two get different y_offsets; the glyph is nudged
# right by GLYPH_X so it centres over the value box.

COL_W=38                       # width of the value box
GLYPH_W=11                     # nerd font glyph advance at this size
GLYPH_X=$(( (COL_W - GLYPH_W) / 2 ))
LABEL_PAD=$(( -(GLYPH_X + GLYPH_W) ))

METRIC_ITEM=(                  # shared geometry for the three metric columns
  icon.font="$FONT:Regular:11"
  icon.color=$GREY
  icon.width=$GLYPH_W
  icon.y_offset=8
  icon.padding_left=$GLYPH_X
  icon.padding_right=0
  label.font="$FONT:Bold:11"
  label=--
  label.color=$GREY
  label.width=$COL_W
  label.align=center
  label.y_offset=-6
  label.padding_left=$LABEL_PAD
  label.padding_right=0
  width=$((COL_W + 4))
  padding_left=2
  padding_right=2
)

cpu_top=(
  icon.drawing=off
  label.font="$FONT:Regular:9"
  label.color=$GREY
  label=--
  padding_left=0
  padding_right=8
  y_offset=-6
  popup.align=right
  click_script="sketchybar --set cpu.top popup.drawing=toggle; $PLUGIN_DIR/cpu_procs.sh"
)

cpu_proc_row=(
  icon.drawing=off
  label.font="$FONT:Regular:11"
  label.color=$LABEL_COLOR
  label.align=left
  label.width=250
  label.padding_left=8
  label.padding_right=8
  label.padding_top=3
  label.padding_bottom=3
  background.height=20
  background.corner_radius=6
  background.color=$TRANSPARENT
  padding_left=0
  padding_right=0
)

cpu_percent=(
  "${METRIC_ITEM[@]}"
  icon=
  update_freq=4
  mach_helper="$HELPER"
)

mem=(
  "${METRIC_ITEM[@]}"
  icon=
)

swap=(
  "${METRIC_ITEM[@]}"
  icon=
  drawing=off
)

cpu_graph=(
  graph.color=$BLUE
  graph.fill_color=$BLUE
  label.drawing=off
  icon.drawing=off
  background.height=24
  background.drawing=on
  background.color=$TRANSPARENT
  padding_left=0
  padding_right=10
  y_offset=-2
)

sketchybar --add item swap right                 \
           --set swap "${swap[@]}"               \
                                                 \
           --add item mem right                  \
           --set mem "${mem[@]}"                 \
                                                 \
           --add item cpu.percent right          \
           --set cpu.percent "${cpu_percent[@]}" \
                                                 \
           --add graph cpu.graph right 36        \
           --set cpu.graph "${cpu_graph[@]}"     \
                                                 \
           --add item cpu.top right              \
           --set cpu.top "${cpu_top[@]}"

# Popup rows: busiest processes, click one to SIGTERM it.
for i in 0 1 2 3 4; do
  sketchybar --add item "cpu.proc.$i" popup.cpu.top \
             --set "cpu.proc.$i" "${cpu_proc_row[@]}" \
               drawing=off
done

sketchybar --set cpu.proc.0 script="$PLUGIN_DIR/cpu_procs.sh" \
                          update_freq=3 \
                          updates=when_shown
