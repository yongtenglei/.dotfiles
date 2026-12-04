# skhd

Keyboard-driven window management for macOS. The bindings here drive
[yabai](https://github.com/koekeishiya/yabai) (and ping `sketchybar` so the bar
redraws after window changes).

```bash
stow skhd
```

The config loaded by skhd is `~/.config/skhd/skhdrc` (this directory). It runs as
a LaunchAgent (`~/Library/LaunchAgents/com.koekeishiya.skhd.plist`), so reload
after editing:

```bash
skhd --restart-service
```

Errors from the daemon (failed yabai calls, unparsable lines) land in
`/tmp/skhd_$USER.err.log`.

## Shortcuts

`alt` = `option`. `1`–`0` map to spaces 1–10.

### Window focus

| Keys | Action |
| --- | --- |
| `alt + h` / `alt + j` / `alt + k` / `alt + l` | focus window west / south / north / east |

### Layout

| Keys | Action |
| --- | --- |
| `alt + t` | toggle floating (`--grid 4:4:1:1:2:2`) |
| `alt + f` | toggle zoom-fullscreen (maximize) |
| `alt + e` | balance windows in the current space |
| `shift + alt + r` | rotate layout 270° |
| `alt + y` / `shift + alt + y` | mirror space along y / x axis |

### Moving windows

| Keys | Action |
| --- | --- |
| `ctrl + alt + h/j/k/l` | warp window (move + split) west / south / north / east |
| `shift + alt + j` / `shift + alt + k` | swap window south / north |
| `shift + alt + h` / `shift + alt + l` | swap window west / east (falls back to the neighbouring display, then inserts into that display's tree) |
| `shift + alt + 1` … `shift + alt + 0` | move window to space 1–10 |
| `alt + q` | close focused window |

### Spaces and displays

| Keys | Action |
| --- | --- |
| `alt + 1` … `alt + 0` | focus space 1–10 |
| `alt + x` / `shift + alt + x` | focus west / east display |
| `alt + z` / `shift + alt + z` | move window to west / east display |

### Apps and scratchpads

| Keys | Action |
| --- | --- |
| `alt + return` | open kitty |
| `alt + b` | open Google Chrome |
| `alt + n` | open neovide |
| `alt + m` | open ChatGPT |
| `alt + w` | toggle WeChat scratchpad |
| `alt + s` | toggle WhatsApp scratchpad |
| `shift + alt + w` | toggle Feishu scratchpad |
| `cmd + alt + w` | recover scratchpad windows |

### Lock screen

| Keys | Action |
| --- | --- |
| `option + shift + s` | **lock the screen** |

Runs `lock-screen.sh` in this directory. macOS 13+ removed Apple's old
`CGSession -suspend` helper, so the script falls back to `pmset displaysleepnow`,
which lands on the lock screen as long as *System Settings → Lock Screen →
Require password after screen saver begins or display is turned off* is set to
**immediately** (check with `sysadminctl -screenLock status`). On older systems
the `CGSession -suspend` path is used instead.

### yabai service

| Keys | Action |
| --- | --- |
| `ctrl + alt + q` / `ctrl + alt + s` / `ctrl + alt + r` | stop / start / restart yabai |
