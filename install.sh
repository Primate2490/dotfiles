#!/usr/bin/env bash
# Bootstrap the i3 rice on a fresh Arch Linux installation.
# Run as a normal user with sudo privileges: ./install.sh
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
wall_dir="${WALLPAPER_DIR:-$HOME/Pictures/wallpapers}"
wallpaper_repo="${WALLPAPER_REPO:-https://github.com/danihek/dh-wallpapers.git}"

log() { printf '\n==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -f /etc/arch-release ] || die "This installer targets Arch Linux."
[ "$(id -u)" -ne 0 ] || die "Run as a normal user with sudo (makepkg refuses to run as root)."
command -v sudo >/dev/null 2>&1 || die "sudo is required."
for dir in alacritty greeter i3 icons mpd nvim picom polybar rofi scripts systemd themes tmux zsh; do
  [ -d "$repo_dir/$dir" ] || die "Missing $dir in $repo_dir — run install.sh from the repo root."
done

# Cache sudo credentials for the whole install so pacman/makepkg don't prompt repeatedly.
sudo -v
( while true; do sudo -n true 2>/dev/null || exit; sleep 60; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
sudo_keepalive=$!
tmp_dir=$(mktemp -d)
cleanup() {
  kill "$sudo_keepalive" 2>/dev/null || true
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

log "Updating system packages..."
sudo pacman -Syu --noconfirm

log "Installing Arch packages..."
pacman_packages=(
  # Base / AUR bootstrap
  base-devel git sudo curl
  # Shell, editor, applications
  zsh neovim tmux librewolf libreoffice-fresh proton-vpn-cli
  # Xorg + display manager / greeter
  xorg-server xorg-xinit xorg-xrandr xorg-setxkbmap xorg-xsetroot
  lightdm lightdm-gtk-greeter
  # Core rice
  i3 polybar rofi alacritty feh libnotify
  # Audio (PulseAudio + pactl via libpulse; no PipeWire / pulseaudio-utils)
  pulseaudio pulseaudio-alsa pavucontrol
  # Network / lock / compositor / media
  networkmanager network-manager-applet xss-lock i3lock picom
  mpd mpc ncmpcpp playerctl
  # Utilities used by scripts and configs
  dex xclip xdotool scrot imagemagick python
  # Input method (IBus + Korean Hangul engine)
  ibus ibus-hangul
  # Flatpak + Asian fonts
  flatpak
  adobe-source-han-serif-cn-fonts adobe-source-han-serif-jp-fonts
  adobe-source-han-serif-kr-fonts adobe-source-han-serif-otc-fonts
  adobe-source-han-serif-tw-fonts
)
sudo pacman -S --needed --noconfirm "${pacman_packages[@]}"

# Universal Xorg graphics baseline: modesetting (built into xorg-server) + mesa
# covers bare-metal Intel/AMD/NVIDIA (basic display) and QEMU virtio-gpu.
# Add only the guest driver/tools that match detected VM hardware.
log "Installing graphics stack..."
graphics_packages=(mesa linux-firmware xf86-input-libinput)
virt=$(systemd-detect-virt 2>/dev/null || printf 'none')
for dev in /sys/bus/pci/devices/*; do
  [ -f "$dev/class" ] || continue
  case "$(<"$dev/class")" in
    0x0300*|0x0301*|0x0302*)
      id="$(printf '%s:%s' "$(<"$dev/vendor")" "$(<"$dev/device")")"
      id="${id//0x/}"
      case "$id" in
        1b36:0100) graphics_packages+=(xf86-video-qxl) ;; # QEMU QXL GPU
      esac
      ;;
  esac
done
case "$virt" in
  oracle|virtualbox) graphics_packages+=(virtualbox-guest-utils) ;;
  vmware)            graphics_packages+=(open-vm-tools) ;;
esac
sudo pacman -S --needed --noconfirm "${graphics_packages[@]}"
printf 'Virtualization: %s (Xorg: modesetting + mesa)\n' "$virt"

log "Installing yay (AUR helper)..."
if ! command -v yay >/dev/null 2>&1; then
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp_dir/yay-bin"
  (cd "$tmp_dir/yay-bin" && makepkg -si --noconfirm)
fi

log "Installing AUR packages (i3-autolayout, JetBrainsMono Nerd Font Mono)..."
yay -S --needed --noconfirm i3-autolayout ttf-jetbrains-mono-nerd

log "Installing Flatpak apps (Chaski RSS reader)..."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --noninteractive -y flathub com.a_chacon.chaski

log "Setting up zsh + Oh My Zsh..."
if [ ! -f "$HOME/.zshrc" ]; then
  cp "$repo_dir/zsh/zshrc" "$HOME/.zshrc"
fi
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
zsh_bin="$(command -v zsh)"
user_name="${USER:-$(id -un)}"
current_shell="$(getent passwd "$user_name" | cut -d: -f7 || true)"
if [ "$current_shell" != "$zsh_bin" ]; then
  sudo chsh -s "$zsh_bin" "$user_name"
fi

log "Copying dotfiles to $config_dir..."
mkdir -p "$config_dir"
# Use trailing-slash copy so existing user files in a config dir are preserved
# (e.g. opencode settings) and repo updates still refresh tracked files.
for item in alacritty greeter i3 icons mpd nvim picom polybar rofi scripts systemd themes tmux; do
  [ -d "$repo_dir/$item" ] || continue
  mkdir -p "$config_dir/$item"
  cp -a "$repo_dir/$item/." "$config_dir/$item/"
done
cp -f "$repo_dir/README.md" "$config_dir/README.md"
find "$config_dir/scripts" "$config_dir/i3/scripts" "$config_dir/polybar" "$config_dir/rofi/scripts" \
  -type f -name '*.sh' -exec chmod +x {} +

# Install custom status icon theme (used by nm-applet) where GTK can find it.
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/icons"
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/icons/rice-status"
cp -r "$config_dir/icons/rice-status" "${XDG_DATA_HOME:-$HOME/.local/share}/icons/rice-status"

# Images must sit directly in the wallpaper directory: wallpaper-selector.sh,
# set-wallpaper.sh and install-greeter.sh all scan it with -maxdepth 1.
first_wallpaper() {
  find "$1" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    -print -quit 2>/dev/null
}

log "Fetching wallpapers into $wall_dir (danihek/dh-wallpapers, ~1.1 GB)..."
if [ -z "$(first_wallpaper "$wall_dir")" ]; then
  if [ -d "$wall_dir" ] && [ -z "$(ls -A "$wall_dir")" ]; then
    rmdir "$wall_dir"
  fi
  if [ -e "$wall_dir" ]; then
    # Directory already has other content: clone to temp and copy just the images.
    git clone --depth 1 --single-branch --branch main "$wallpaper_repo" "$tmp_dir/dh-wallpapers"
    mkdir -p "$wall_dir"
    find "$tmp_dir/dh-wallpapers" -maxdepth 1 -type f \
      \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
      -exec cp -t "$wall_dir" {} +
  else
    git clone --depth 1 --single-branch --branch main "$wallpaper_repo" "$wall_dir"
  fi
fi

log "Setting up tmux (oh-my-tmux)..."
oh_my_tmux="$HOME/.local/share/tmux/oh-my-tmux"
if [ ! -d "$oh_my_tmux/.git" ]; then
  git clone --depth 1 https://github.com/gpakosz/.tmux.git "$oh_my_tmux"
fi
tmux_rel=$(realpath --relative-to="$config_dir/tmux" "$oh_my_tmux/.tmux.conf")
ln -sfn "$tmux_rel" "$config_dir/tmux/tmux.conf"

# PulseAudio user unit is started on graphical login via systemd --user wants.
if [ -f "/usr/lib/systemd/user/pulseaudio.service" ]; then
  mkdir -p "$config_dir/systemd/user/default.target.wants"
  ln -sfn "/usr/lib/systemd/user/pulseaudio.service" "$config_dir/systemd/user/default.target.wants/pulseaudio.service"
fi

# Configure the shared (system) mpd.service shipped by the mpd package.
# The rice used to enable /usr/lib/systemd/user/mpd.service; drop that legacy unit.
log "Configuring system mpd service..."
sed "s|@HOME@|$HOME|g" "$repo_dir/mpd/mpd.conf" > "$tmp_dir/mpd.conf"
sudo install -d -o mpd -g mpd -m 755 /var/lib/mpd/music /var/lib/mpd/playlists
sudo install -m 644 "$tmp_dir/mpd.conf" /etc/mpd.conf
# The system mpd user needs to traverse $HOME to reach ~/Music.
chmod o+x "$HOME" 2>/dev/null || true
systemctl --user disable --now mpd.service 2>/dev/null || true
rm -f "$config_dir/systemd/user/default.target.wants/mpd.service"

[ -f "$config_dir/themes/current" ] || printf 'nord\n' > "$config_dir/themes/current"
RICE_ROOT="$config_dir" "$config_dir/scripts/apply-theme.sh" "$(<"$config_dir/themes/current")" >/dev/null 2>&1 || true

# Use systemd-resolved with Quad9 (DNSSEC + DNS-over-TLS, no fallback, route all domains).
log "Configuring systemd-resolved (Quad9 DNSSEC + DoT)..."
sudo install -d -m 755 /etc/systemd/resolved.conf.d
sudo install -m 644 "$repo_dir/systemd/resolved.conf.d/99-rice-quad9.conf" /etc/systemd/resolved.conf.d/99-rice-quad9.conf
sudo ln -sfn /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
sudo systemctl enable --now systemd-resolved
sudo systemctl restart systemd-resolved

# Make IBus the default input method (GTK/Qt/XIM) and enable the Hangul engine.
log "Configuring IBus (default input method + Korean Hangul)..."
if ! sudo grep -q '^# >>> rice-ibus >>>$' /etc/environment 2>/dev/null; then
  sudo tee -a /etc/environment >/dev/null <<'ENV'

# >>> rice-ibus >>>
GTK_IM_MODULE=ibus
QT_IM_MODULE=ibus
XMODIFIERS=@im=ibus
DEFAULT_IM_MODULE=ibus
IBUS_USE_PORTAL=1
# <<< rice-ibus <<<
ENV
fi
sudo install -d -m 755 /etc/dconf/profile /etc/dconf/db/local.d
sudo tee /etc/dconf/profile/user >/dev/null <<'PROFILE'
user-db:user
system-db:local
PROFILE
sudo tee /etc/dconf/db/local.d/99-rice-ibus >/dev/null <<'DCONF'
[org.freedesktop/ibus/general]
# IBus sets the XKB layout (us / ru / kr) per engine
use-system-keyboard-layout=false
preload-engines=['xkb:us::eng', 'xkb:ru::rus', 'hangul']

[org.freedesktop/ibus/general/hotkey]
# Leave Super+Space to i3's layout switcher
triggers=@as []
next-engine=@as []
DCONF
sudo dconf update

log "Enabling services..."
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now mpd
sudo systemctl enable lightdm
sudo systemctl set-default graphical.target
for svc in vboxservice.service vmtoolsd.service; do
  if [ -f "/usr/lib/systemd/system/$svc" ]; then
    sudo systemctl enable --now "$svc"
  fi
done

log "Installing LightDM greeter theme..."
RICE_ROOT="$config_dir" "$config_dir/scripts/install-greeter.sh"

log "Done. Reboot (or run 'sudo systemctl start lightdm') to reach the login screen."
"$config_dir/scripts/check-deps.sh" || true
