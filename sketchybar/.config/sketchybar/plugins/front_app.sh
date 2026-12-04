#!/bin/bash

# `--update` (forced) fires with an empty INFO; keep the last app instead of blanking
[ -z "$INFO" ] && exit 0

ICON=$("$CONFIG_DIR/plugins/icon_map.sh" "$INFO")

sketchybar --set "$NAME" label="$INFO" icon="$ICON"
