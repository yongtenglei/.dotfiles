# Rey's dotfiles

## Basic Usage

Manage a module:

```bash
stow <module_name>
```

Delete a module:

```bash
stow -D <module_name>
```

## Zsh Config

```bash
stow zsh
```

And then copy zshrc and zimrc to ~/.zshrc ~/.zimrc manually.

## Desktops and Scripts

```bash
stow scripts
stow desktops
```

Scripts locate at `~/.scripts/`, and desktop files at `~/.local/share/applications/`. And you need specify your `username` in desktop scripts.

```desktop
[Desktop Entry]
Name=youtube
Exec=/home/<username>/.scripts/youtube
Type=Application
Terminal=false
Icon=utilities-terminal
```

⚠️ Make sure your scripts have proper permission (especially the execution permission)

```bash
chmod +x <scripts_name>
```

And then, update your desktop database by

```bash
update-desktop-database ~/.local/share/applications/
```

Now, your wofi/rofi will recognize your desktop files successfully.

## skhd (macOS hotkeys)

```bash
stow skhd
```

Window-management hotkeys for macOS (yabai + sketchybar). Full keymap in
[`skhd/.config/skhd/README.md`](skhd/.config/skhd/README.md).

Lock the screen with `option + shift + s`.
