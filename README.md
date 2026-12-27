# Dotfiles

[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?logo=archlinux&logoColor=white)](https://archlinux.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-58E1FF?logo=hyprland&logoColor=black)](https://hypr.land/)
[![Wayland](https://img.shields.io/badge/Wayland-FFBC00?logo=wayland&logoColor=black)](https://wayland.freedesktop.org/)
[![NVIDIA](https://img.shields.io/badge/NVIDIA-76B900?logo=nvidia&logoColor=white)](./.config/hypr/conf/nvidia.lua)
[![Lua](https://img.shields.io/badge/config-Lua-2C2D72?logo=lua&logoColor=white)](./.config/hypr)

Configuration files and assets for an Arch Linux desktop built on
[Hyprland](https://hypr.land/), with tonish as its desktop shell.

https://github.com/user-attachments/assets/7b247a8c-477b-4e10-9877-bc6708d388e6

> [!NOTE]
> Some key bindings and autostart entries call programs and scripts that are
> not included here, for example [OpenRGB](https://openrgb.org/) or helpers in
> `~/.local/bin`.

## Components

- **Compositor:** [Hyprland](https://hypr.land/), configured in its [native Lua API](https://wiki.hypr.land/)
- **Shell:** tonish, built separately and not part of this repository
- **Wallpaper:** [skwd-wall](https://github.com/liixini/skwd-wall)
- **Greeter / lock screen:** [SDDM](https://github.com/sddm/sddm) with [qylock](https://github.com/Darkkal44/qylock)
- **File manager:** [Luciole](https://github.com/noctalia-dev/luciole)
- **Terminal:** [kitty](https://sw.kovidgoyal.net/kitty/) with [yazi](https://github.com/sxyazi/yazi), which plays videos inside kitty and [GIFs in its preview](./.config/yazi/plugins/gif-play.yazi/main.lua)
- **System info:** [btop](https://github.com/aristocratos/btop), [fastfetch](https://github.com/fastfetch-cli/fastfetch)
- **Editors:** [Zed](https://zed.dev/), [Vim](https://www.vim.org/)
- **Browser:** [Zen](https://zen-browser.app/)
- **Media:** [mpv](https://mpv.io/), [Spotify](https://www.spotify.com/) with [Spicetify](https://spicetify.app/), [Vesktop](https://github.com/Vencord/Vesktop)
- **Boot:** [GRUB](https://www.gnu.org/software/grub/) theme and [Plymouth](https://gitlab.freedesktop.org/plymouth/plymouth) splash

## Multiple machines

Hyprland reads `/etc/hostname` on startup and links the matching files
([`conf/hostfiles.lua`](./.config/hypr/conf/hostfiles.lua)). Unknown hosts get a
warning at login.

- **`Z790E`:** [monitors](./.config/hypr/conf/hosts/Z790E.lua), [skwd-wall](./.config/skwd-wall-v2/config.Z790E.json)
- **`X13GEN5`:** [monitors](./.config/hypr/conf/hosts/X13GEN5.lua), [skwd-wall](./.config/skwd-wall-v2/config.X13GEN5.json)
- ***other*:** [default monitors](./.config/hypr/conf/hosts/default.lua), built-in skwd-wall defaults

A host's file also holds what else differs on that machine. `X13GEN5` sets
`print_key = false`, which leaves <kbd>Print</kbd> and <kbd>SHIFT</kbd> +
<kbd>Print</kbd> unbound; <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>S</kbd>
takes a screenshot of a region on every host. It also sets
`notification_font_size = 16`, for Hyprland's notifications on its small panel,
and `nvidia = false`, which skips the search for an Nvidia GPU and the warning
that there is none.

## Key bindings

The complete list is in [`conf/keybinds.lua`](./.config/hypr/conf/keybinds.lua).

- <kbd>SUPER</kbd> + <kbd>RETURN</kbd>: Terminal
- <kbd>SUPER</kbd> + <kbd>R</kbd>: Application launcher
- <kbd>SUPER</kbd> + <kbd>E</kbd>: File manager (add <kbd>SHIFT</kbd> for yazi)
- <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>C</kbd>: Close window
- <kbd>SUPER</kbd> + <kbd>F</kbd>: Toggle floating
- <kbd>SUPER</kbd> + <kbd>M</kbd>: Toggle fullscreen
- <kbd>SUPER</kbd> + <kbd>H</kbd> <kbd>J</kbd> <kbd>K</kbd> <kbd>L</kbd>: Move focus
- <kbd>SUPER</kbd> + <kbd>1</kbd>–<kbd>5</kbd>: Switch workspace (add <kbd>SHIFT</kbd> to move the window)
- <kbd>CTRL</kbd> + <kbd>ALT</kbd> + <kbd>L</kbd>: Lock screen
- <kbd>SUPER</kbd> + <kbd>SHIFT</kbd> + <kbd>Q</kbd>: Power menu

## Tests

`bash tests/run.sh` runs the tests of the key bindings and the window rules.
They load the configuration against a stand-in for Hyprland, in a temporary
home directory, so they need Lua and no running Hyprland.

## Install notes

- [Installing Arch Linux](./docs/archlinux-installation.md)
- [After the installation](./docs/archlinux-post-install.md)

## Earlier setups

#### [eww](https://github.com/elkowar/eww) · October 2024

<p align="center">
  <img src="./assets/impressions/legacy-third.png" width="400"/>
</p>

#### [eww](https://github.com/elkowar/eww) · July 2024

<p align="center">
  <img src="./assets/impressions/legacy-second.png" width="400"/>
</p>

#### [eww](https://github.com/elkowar/eww) · April 2023

<p align="center">
  <img src="./assets/impressions/legacy-first-workflow.gif" width="400"/>
  <img src="./assets/impressions/legacy-first-wall.png" width="400"/>
</p>
<p align="center">
  <img src="./assets/impressions/legacy-first-rofi.png" width="400"/>
</p>
