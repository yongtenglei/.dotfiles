#!/bin/bash
# Usage: lock-screen.sh
# Lock the screen.
#
# macOS 13+ no longer ships the old CGSession helper, so fall back to sleeping
# the display: with System Settings > Lock Screen > "Require password after
# screen saver begins or display is turned off" set to "immediately", that
# takes the machine straight to the lock screen.

CGSESSION="/System/Library/CoreServices/Menu Extras/User.menu/Contents/Resources/CGSession"

if [ -x "$CGSESSION" ]; then
    "$CGSESSION" -suspend
else
    pmset displaysleepnow
fi
