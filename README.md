# i3 Rice (Dotfiles)

A lightweight, themeable i3 rice for Arch Linux / VMs: i3, Polybar, Rofi, Alacritty, Neovim, GTK3, and a matching LightDM greeter.

## Install

**Fresh Arch Linux** (normal user with `sudo`):

```bash
git clone https://github.com/Primate2490/dotfiles.git
cd dotfiles
./install.sh
```

Installs packages from `pacman` (auto-detecting QEMU/VirtualBox/VMware guest graphics; modesetting + mesa on bare metal), bootstraps `yay` for `i3-autolayout` + `ttf-jetbrains-mono-nerd`, copies the rice into `~/.config`, pulls wallpapers from [danihek/dh-wallpapers](https://github.com/danihek/dh-wallpapers) into `~/Pictures/wallpapers` (~1.1 GB; override with `WALLPAPER_DIR`/`WALLPAPER_REPO` or skip by pre-populating the folder), enables NetworkManager/LightDM with `graphical.target`, and themes the greeter. Reboot straight into the login screen.

**Drop-in into an existing `~/.config`:** copy the config folders, ensure `*.sh` scripts are executable, restart i3, then optionally run `~/.config/scripts/install-greeter.sh`.

## Themes

`~/.config/scripts/apply-theme.sh <name>` recolors i3, Polybar, Rofi, Alacritty, Neovim, GTK3 apps, and the greeter from `themes/<name>.env`. Switch with `Mod+Shift+t`; add a theme by copying `themes/nord.env`.

## Greeter

`~/.config/scripts/install-greeter.sh` installs the GTK3 theme in `/usr/share/themes/rice-greeter`, a drop-in in `/etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf`, the desktop wallpaper, and `/etc/lightdm/lightdm.conf.d/99-rice.conf` (sets `lightdm-gtk-greeter` and runs `i3/display.local.sh` before the greeter so it gets the full screen size). Preview with `dm-tool switch-to-greeter`.

## Shortcuts (`Mod` = Super)

| Keys | Action |
|---|---|
| `Return`, `b`, `d`, `Shift+d` | Terminal, browser, launcher, run command |
| `Shift+t`, `Shift+w`, `Shift+x`, `Shift+s` | Theme / wallpaper / power / settings menus |
| `Shift+m`, `Space` | Toggle picom / keyboard layout |
| `Print`, `Shift+Print`, `Mod+Print` | Screenshot menu / area / window |
| `f`, `Shift+Space`, `c` | Fullscreen / floating / close |
| `h/v`, `s/w/e`, `r` | Split / layout / resize |
| `1..0`, `Shift+1..0` | Switch / move workspace |
| `Shift+c`, `Shift+r`, `Shift+e` | Reload / restart / exit i3 |

## Customization

- **Display:** copy `i3/display.local.sh.example` to `~/.config/i3/display.local.sh` and set your xrandr modes; both i3 and the greeter use it.
- **Wallpapers:** put images in `~/Pictures/wallpapers` (or set `WALLPAPER_DIR`) and pick with `Mod+Shift+w`; falls back to the theme's solid background.
- **Polybar monitor:** `MONITOR=HDMI-1 ~/.config/polybar/launch.sh`.
- **Dependency check:** `~/.config/scripts/check-deps.sh`.

Core deps: `i3 polybar rofi alacritty feh xorg-xrandr xorg-setxkbmap pulseaudio-utils lightdm-gtk-greeter` + `ttf-jetbrains-mono-nerd` (AUR). Optional: `picom`, `NetworkManager`/`nm-applet`, `mpd`/`mpc`, `playerctl`, `xss-lock`/`i3lock`, `dex`, `i3-autolayout` (AUR), `scrot`/`maim`/`imagemagick`, `xclip`, clipboard managers. `install.sh` handles all of them.

MIT (see `LICENSE`).
