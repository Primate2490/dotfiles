# i3 Rice (Dotfiles)

A lightweight, themeable i3 rice for Arch Linux / VMs: i3, Polybar, Rofi, Alacritty, Neovim, GTK3, and a matching LightDM greeter.

## Install

**Fresh Arch Linux** (normal user with `sudo`):

```bash
git clone https://github.com/Primate2490/dotfiles.git
cd dotfiles
./install.sh
```

Installs packages from `pacman` (`zsh`, `neovim`, `librewolf`, `libreoffice-fresh`, `proton-vpn-cli`, `pulseaudio` + `libpulse` for `pactl` + `pavucontrol`, no PipeWire/pulseaudio-utils; auto-detecting QEMU/VirtualBox/VMware guest graphics; modesetting + mesa on bare metal), bootstraps `yay` for `i3-autolayout` + `ttf-jetbrains-mono-nerd`, installs the Adobe Source Han Serif CJK font packages and Flatpak with Chaski (`com.a_chacon.chaski` from Flathub), makes IBus the default input method (`GTK_IM_MODULE`/`QT_IM_MODULE`/`XMODIFIERS`, `IBUS_USE_PORTAL=1` for Flatpak) with EN / RU / Korean Hangul (`ibus-hangul`) engines switched by `Super+Space` (IBus applies the matching XKB layout automatically), sets `JetBrainsMono Nerd Font Mono` as the system font (`/etc/fonts/conf.d/99-rice-jetbrains-mono.conf`) and in the terminal/bar/greeter, installs Oh My Zsh and makes `zsh` the default shell, copies the rice (including this README) into `${XDG_CONFIG_HOME:-$HOME/.config}`, pulls wallpapers from [danihek/dh-wallpapers](https://github.com/danihek/dh-wallpapers) into `~/Pictures/wallpapers` (~1.1 GB; override with `WALLPAPER_DIR`/`WALLPAPER_REPO` or skip by pre-populating the folder), configures `systemd-resolved` with Quad9 (`DNSSEC=yes`, `DNSOverTLS=yes`, `Domains=~.`, empty `FallbackDNS`) via `/etc/systemd/resolved.conf.d/99-rice-quad9.conf`, enables NetworkManager / the shared system `mpd.service` / LightDM with `graphical.target`, and themes the greeter. Reboot straight into the login screen.

**Drop-in into an existing config directory:** copy the config folders and `README.md`, ensure `*.sh` scripts are executable, restart i3, then optionally run `scripts/install-greeter.sh`.

## Themes

`~/.config/scripts/apply-theme.sh <name>` recolors i3, Polybar, Rofi, Alacritty, Neovim, GTK3 apps, and the greeter from `themes/<name>.env`. Switch with `Mod+Shift+t`; add a theme by copying `themes/nord.env`.

## Greeter

`~/.config/scripts/install-greeter.sh` installs the GTK3 theme in `/usr/share/themes/rice-greeter`, a drop-in in `/etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf`, the desktop wallpaper (cropped to the active screen resolution), and `/etc/lightdm/lightdm.conf.d/99-rice.conf` (sets `lightdm-gtk-greeter` and runs `rice-display-setup.sh` before the greeter so it gets the full screen size). Preview with `dm-tool switch-to-greeter`.

## Shortcuts (`Mod` = Super)

| Keys | Action |
|---|---|
| `Return`, `b`, `d`, `Shift+d` | Terminal, browser, launcher, run command |
| `m` | ncmpcpp (floating music player) |
| `Shift+t`, `Shift+w`, `Shift+x`, `Shift+s` | Theme / wallpaper / power / settings menus |
| `Shift+m`, `Space` | Toggle picom / cycle input language (EN → RU → KR) |
| `Print`, `Shift+Print`, `Mod+Print` | Screenshot menu / area / window |
| `f`, `Shift+Space`, `c` | Fullscreen / floating / close |
| `h/v`, `s/w/e`, `r` | Split / layout / resize |
| `1..0`, `Shift+1..0` | Switch / move workspace |
| `Shift+c`, `Shift+r`, `Shift+e` | Reload / restart / exit i3 |

## Customization

- **Display:** `~/.config/scripts/display-setup.sh` automatically selects the best xrandr mode (prefers `1920x1080`, then the largest sane 16:9/16:10 mode) before both the greeter and i3 set wallpapers. Override the mode with `RICE_DISPLAY_MODE=2560x1440`, or copy `i3/display.local.sh.example` to `~/.config/i3/display.local.sh` for a custom xrandr layout; both i3 and the greeter use it.
- **Wallpapers:** put images in `~/Pictures/wallpapers` (or set `WALLPAPER_DIR`) and pick with `Mod+Shift+w`; `feh --bg-fill` scales them to the actual screen resolution, and the greeter background is cropped to match. Falls back to the theme's solid background.
- **Music:** the shared system `mpd.service` uses `/etc/mpd.conf` and `~/Music` (the installer grants the `mpd` user traverse access to `$HOME`); it is enabled with `sudo systemctl enable --now mpd`.
- **Polybar monitor:** `MONITOR=HDMI-1 ~/.config/polybar/launch.sh`.
- **Dependency check:** `~/.config/scripts/check-deps.sh`.

Core deps: `i3 polybar rofi alacritty feh xorg-xrandr xorg-setxkbmap ibus ibus-hangul pulseaudio libpulse pavucontrol lightdm-gtk-greeter zsh python` + `ttf-jetbrains-mono-nerd` (AUR). Applications: `neovim librewolf libreoffice-fresh proton-vpn-cli`. Optional: `picom`, `NetworkManager`/`nm-applet`, `mpd`/`mpc`, `playerctl`, `xss-lock`/`i3lock`, `dex`, `i3-autolayout` (AUR), `scrot`/`maim`/`imagemagick`, `xclip`, clipboard managers. `install.sh` handles all of them.

MIT (see `LICENSE`).
