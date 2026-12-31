#!/usr/bin/env bash
set -euo pipefail

theme="${1:-}"
root="${RICE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}}"
theme_file="$root/themes/$theme.env"

if [ -z "$theme" ] || [ ! -f "$theme_file" ]; then
  echo "Usage: $(basename "$0") <theme>" >&2
  echo "Available themes:" >&2
  find "$root/themes" -maxdepth 1 -type f -name '*.env' -printf '  - %f\n' | sed 's/\.env$//' | sort >&2
  exit 1
fi

# shellcheck disable=SC1090
. "$theme_file"

# i3 colors (include defines colors and applies window colors)
mkdir -p "$root/i3/colors"
cat > "$root/i3/colors/theme.conf" <<CONF
set \$bg      $BG
set \$bg_alt  $BG_ALT
set \$fg      $FG
set \$fg_dim  $FG_DIM
set \$accent  $ACCENT
set \$urgent  $URGENT

client.focused          \$accent \$accent \$bg     \$accent \$accent
client.focused_inactive \$bg_alt \$bg_alt \$fg_dim \$bg_alt \$bg_alt
client.unfocused        \$bg_alt \$bg     \$fg_dim \$bg_alt \$bg_alt
client.urgent           \$urgent \$urgent \$bg     \$urgent \$urgent
CONF

# polybar colors
mkdir -p "$root/polybar/colors"
cat > "$root/polybar/colors/theme.ini" <<CONF
[theme]
background = $BG
foreground = $FG
alt = $BG_ALT
accent = $ACCENT
urgent = $URGENT
dim = $FG_DIM
CONF

# alacritty colors
mkdir -p "$root/alacritty/colors"
cat > "$root/alacritty/colors/theme.toml" <<CONF
[colors.primary]
background = "$BG"
foreground = "$FG"

[colors.cursor]
cursor = "$FG"
text = "$BG"

[colors.selection]
background = "$BG_ALT"
text = "CellForeground"

[colors.normal]
black = "$BG_ALT"
red = "$URGENT"
green = "$GREEN"
yellow = "$YELLOW"
blue = "$ACCENT"
magenta = "$ACCENT"
cyan = "$ACCENT"
white = "$FG"

[colors.bright]
black = "$FG_DIM"
red = "$URGENT"
green = "$GREEN"
yellow = "$YELLOW"
blue = "$ACCENT"
magenta = "$ACCENT"
cyan = "$ACCENT"
white = "$FG"
CONF

# rofi theme (generated to match the rice)
mkdir -p "$root/rofi/themes"
cat > "$root/rofi/themes/$NAME.rasi" <<CONF
* {
    bg:      ${BG}ee;
    bg-alt:  $BG_ALT;
    fg:      $FG;
    fg-dim:  $FG_DIM;
    accent:  $ACCENT;
    urgent:  $URGENT;
    background-color: transparent;
    text-color: @fg;
}

window {
    location: center;
    width: 32%;
    border: 2px;
    border-color: @accent;
    border-radius: 14px;
    background-color: @bg;
}

mainbox {
    padding: 20px;
    spacing: 14px;
    children: [ inputbar, message, listview ];
}

inputbar {
    padding: 12px 14px;
    spacing: 10px;
    background-color: @bg-alt;
    border-radius: 10px;
    children: [ prompt, entry ];
}

prompt {
    text-color: @accent;
}

entry {
    placeholder: "Type to filter...";
    placeholder-color: @fg-dim;
    cursor-color: @accent;
}

message {
    padding: 8px 12px;
    background-color: @bg-alt;
    border-radius: 8px;
}

textbox {
    text-color: @fg-dim;
}

listview {
    lines: 8;
    columns: 1;
    fixed-height: false;
    spacing: 6px;
    scrollbar: false;
    cycle: true;
}

element {
    padding: 10px 12px;
    border-radius: 10px;
    spacing: 10px;
}

element normal.normal,
element alternate.normal {
    background-color: transparent;
    text-color: @fg;
}

element selected.normal {
    background-color: @bg-alt;
    text-color: @accent;
    border: 1px;
    border-color: @accent;
}

element-icon {
    size: 1.2em;
    vertical-align: 0.5;
}

element-text {
    vertical-align: 0.5;
    text-color: inherit;
    highlight: inherit;
}
CONF
ln -sfn "$NAME.rasi" "$root/rofi/themes/current.rasi"

# neovim (small generated colorscheme, no plugins needed)
mkdir -p "$root/nvim/colors"
cat > "$root/nvim/colors/current.lua" <<CONF
vim.cmd("hi clear")
if vim.fn.exists("syntax_on") == 1 then vim.cmd("syntax reset") end
vim.g.colors_name = "rice"
vim.o.termguicolors = true
vim.o.background = "dark"

local c = {
  bg = "$BG", bg_alt = "$BG_ALT", fg = "$FG", dim = "$FG_DIM",
  accent = "$ACCENT", urgent = "$URGENT", green = "$GREEN", yellow = "$YELLOW",
}
local function hi(g, o) vim.api.nvim_set_hl(0, g, o) end

hi("Normal",       { fg = c.fg, bg = c.bg })
hi("NormalFloat",  { fg = c.fg, bg = c.bg_alt })
hi("FloatBorder",  { fg = c.accent, bg = c.bg_alt })
hi("CursorLine",   { bg = c.bg_alt })
hi("CursorLineNr", { fg = c.accent, bold = true })
hi("LineNr",       { fg = c.dim })
hi("Visual",       { bg = c.bg_alt })
hi("Search",       { fg = c.bg, bg = c.yellow })
hi("IncSearch",    { fg = c.bg, bg = c.accent })
hi("StatusLine",   { fg = c.fg, bg = c.bg_alt })
hi("StatusLineNC", { fg = c.dim, bg = c.bg_alt })
hi("VertSplit",    { fg = c.bg_alt })
hi("WinSeparator", { fg = c.bg_alt })
hi("Pmenu",        { fg = c.fg, bg = c.bg_alt })
hi("PmenuSel",     { fg = c.bg, bg = c.accent })
hi("MatchParen",   { fg = c.accent, bold = true })
hi("Comment",      { fg = c.dim, italic = true })
hi("Constant",     { fg = c.yellow })
hi("String",       { fg = c.green })
hi("Identifier",   { fg = c.fg })
hi("Function",     { fg = c.accent })
hi("Statement",    { fg = c.accent })
hi("Keyword",      { fg = c.accent })
hi("Type",         { fg = c.yellow })
hi("Special",      { fg = c.urgent })
hi("DiagnosticError", { fg = c.urgent })
hi("DiagnosticWarn",  { fg = c.yellow })
hi("DiagnosticInfo",  { fg = c.accent })
hi("DiagnosticHint",  { fg = c.green })
hi("GitSignsAdd",     { fg = c.green })
hi("GitSignsChange",  { fg = c.yellow })
hi("GitSignsDelete",  { fg = c.urgent })
CONF

# opencode (update only the theme and preserve other CLI settings)
mkdir -p "$root/opencode"
cli_json="$root/opencode/cli.json"
opencode_theme="${OPENCODE_THEME:-$NAME}"
if command -v python3 >/dev/null 2>&1; then
  OPENCODE_THEME="$opencode_theme" python3 - "$cli_json" <<'PY'
import json
import os
import sys

path = sys.argv[1]
data = {}
try:
    with open(path, encoding="utf-8") as f:
        loaded = json.load(f)
    if isinstance(loaded, dict):
        data = loaded
except (OSError, ValueError):
    pass
data["$schema"] = "https://opencode.ai/v2/cli.json"
theme = data.get("theme")
if not isinstance(theme, dict):
    theme = {}
theme["name"] = os.environ["OPENCODE_THEME"]
data["theme"] = theme
tmp = f"{path}.tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
PY
else
  cat > "$cli_json" <<JSON
{
  "\$schema": "https://opencode.ai/v2/cli.json",
  "theme": {
    "name": "$opencode_theme"
  }
}
JSON
fi

# greeter (LightDM GTK greeter theme + drop-in config, deployed with scripts/install-greeter.sh)
mkdir -p "$root/greeter"
cat > "$root/greeter/theme.css" <<CSS
/* Generated by scripts/apply-theme.sh — theme: $NAME */
/* LightDM GTK greeter theme matching the i3 rice */

@define-color rice_bg       $BG;
@define-color rice_bg_alt   $BG_ALT;
@define-color rice_fg       $FG;
@define-color rice_fg_dim   $FG_DIM;
@define-color rice_accent   $ACCENT;
@define-color rice_urgent   $URGENT;

/* Built-in greeter overrides (layout indicator, menus) follow the rice palette */
@define-color theme_selected_bg_color $ACCENT;
@define-color theme_selected_fg_color $BG;
@define-color menu_fg_color $FG;

/* Keep the overlay transparent so the background image/wallpaper shows through */
.lightdm-gtk-greeter {
    background-color: transparent;
    color: @rice_fg;
    font: 11px "JetBrainsMono Nerd Font Mono", monospace;
}

/* Top panel (Polybar tone) */
#panel_window {
    background-color: alpha(@rice_bg, 0.92);
    color: @rice_fg;
    border-bottom: 1px solid alpha(@rice_accent, 0.45);
    box-shadow: none;
    text-shadow: none;
    icon-shadow: none;
    font: 11px "JetBrainsMono Nerd Font Mono", monospace;
}

#panel_window .menubar,
#panel_window .menubar > .menuitem {
    background-color: transparent;
    color: @rice_fg;
    font: 11px "JetBrainsMono Nerd Font Mono", monospace;
    text-shadow: none;
    icon-shadow: none;
}

#panel_window .menubar > .menuitem:hover {
    background-color: alpha(@rice_bg_alt, 0.9);
    color: @rice_accent;
}

#panel_window .menubar .menuitem:insensitive {
    color: @rice_fg_dim;
}

#panel_window .menubar .menu,
#login_window .menu {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border: 1px solid @rice_accent;
    border-radius: 8px;
    padding: 4px;
    box-shadow: 0 6px 18px alpha(black, 0.45);
}

#panel_window .menubar .menu .menuitem,
#login_window .menu .menuitem {
    background-color: transparent;
    color: @rice_fg;
    padding: 6px 12px;
    border-radius: 6px;
}

#panel_window .menubar .menu .menuitem:hover,
#panel_window .menubar .menu .menuitem:selected,
#login_window .menu .menuitem:hover,
#login_window .menu .menuitem:selected {
    background-color: @rice_accent;
    color: @rice_bg;
}

/* Login / power dialog: rounded card with accent border */
#login_window,
#power_window {
    border: none;
    border-radius: 14px;
    background-color: alpha(@rice_bg, 0.94);
    color: @rice_fg;
    box-shadow: inset 0 0 0 2px @rice_accent,
                0 12px 40px alpha(black, 0.5);
}

#login_box,
#login_window #content_frame,
#login_window #buttonbox_frame,
#power_window #content_frame,
#power_window #buttonbox_frame {
    background-color: transparent;
    border: none;
    box-shadow: none;
}

/* User avatar */
#user_image_border {
    background-color: @rice_bg_alt;
    border-radius: 999px;
    box-shadow: inset 0 0 0 1px alpha(@rice_accent, 0.6);
}

#user_image {
    background-color: @rice_bg_alt;
    color: @rice_accent;
    border-radius: 999px;
}

/* User selector */
#login_window #user_combobox {
    color: @rice_fg;
    font: 15px "JetBrainsMono Nerd Font Mono", monospace;
}

#login_window #user_combobox .button,
#login_window #user_combobox .button:hover,
#login_window #user_combobox .button:active,
#login_window #user_combobox .button:focus {
    background: none;
    border: none;
    box-shadow: none;
    padding: 4px 8px;
}

#login_window #user_combobox .arrow {
    color: @rice_accent;
}

/* Username / password fields (Rofi inputbar look) */
#login_window #prompt_entry {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border: 1px solid alpha(@rice_fg_dim, 0.45);
    border-radius: 8px;
    padding: 8px 10px;
    box-shadow: none;
    caret-color: @rice_accent;
    font: 12px "JetBrainsMono Nerd Font Mono", monospace;
}

#login_window #prompt_entry:focus {
    border-color: @rice_accent;
    box-shadow: inset 0 0 0 1px @rice_accent;
}

#login_window #prompt_entry:selected {
    background-color: @rice_accent;
    color: @rice_bg;
}

#login_window #prompt_entry.placeholder {
    color: @rice_fg_dim;
}

/* Buttons: Log In / power OK use the accent, others stay neutral */
#login_window .button,
#power_window .button {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border: 1px solid alpha(@rice_fg_dim, 0.55);
    border-radius: 8px;
    padding: 6px 18px;
    box-shadow: none;
    text-shadow: none;
    font: 12px "JetBrainsMono Nerd Font Mono", monospace;
}

#login_window .button:hover,
#power_window .button:hover {
    border-color: @rice_accent;
    color: @rice_accent;
}

#login_window #login_button,
#power_window #power_ok_button {
    background-color: @rice_accent;
    color: @rice_bg;
    border-color: @rice_accent;
    font-weight: bold;
}

#login_window #login_button:hover,
#power_window #power_ok_button:hover {
    background-color: @rice_fg;
    color: @rice_bg;
    border-color: @rice_fg;
}

/* PAM authentication messages */
#greeter_infobar {
    background-color: @rice_urgent;
    color: @rice_bg;
    border: none;
    font: bold 11px "JetBrainsMono Nerd Font Mono", monospace;
}
CSS

cat > "$root/greeter/lightdm-gtk-greeter.conf" <<CONF
# Generated by scripts/apply-theme.sh — theme: $NAME
# Deployed to /etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf
[greeter]
theme-name=rice-greeter
background=$BG
user-background=false
font-name=JetBrainsMono Nerd Font Mono 11
icon-theme-name=Adwaita
indicators=~session;~layout;~a11y;~power;~clock
clock-format=%a %H:%M
panel-position=top
position=50% 50%
hide-user-image=true
round-user-image=true
default-session=i3
CONF

# GTK3 apps (user stylesheet + settings, gitignored local state)
mkdir -p "$root/gtk-3.0"
cat > "$root/gtk-3.0/gtk.css" <<CSS
/* Generated by scripts/apply-theme.sh — theme: $NAME */
/* Matches i3, Polybar, Rofi and the LightDM greeter */

@define-color rice_bg     $BG;
@define-color rice_bg_alt $BG_ALT;
@define-color rice_fg     $FG;
@define-color rice_fg_dim $FG_DIM;
@define-color rice_accent $ACCENT;
@define-color rice_urgent $URGENT;

/* Adwaita/GTK color aliases */
@define-color theme_bg_color $BG;
@define-color theme_base_color $BG_ALT;
@define-color theme_fg_color $FG;
@define-color theme_text_color $FG;
@define-color theme_selected_bg_color $ACCENT;
@define-color theme_selected_fg_color $BG;
@define-color theme_tooltip_bg_color $BG_ALT;
@define-color theme_tooltip_fg_color $FG;
@define-color bg_color $BG;
@define-color base_color $BG_ALT;
@define-color fg_color $FG;
@define-color text_color $FG;
@define-color selected_bg_color $ACCENT;
@define-color selected_fg_color $BG;
@define-color menu_color $BG_ALT;
@define-color menu_fg_color $FG;
@define-color error_bg_color $URGENT;

window.background,
dialog.background,
popover.background,
menu,
.tooltip,
.notebook,
.sidebar,
list,
treeview,
.view {
    background-color: @rice_bg;
    color: @rice_fg;
}

headerbar,
.titlebar {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border-bottom: 1px solid alpha(@rice_accent, 0.6);
    box-shadow: none;
}

button,
.button {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border: 1px solid alpha(@rice_fg_dim, 0.45);
    border-radius: 6px;
    padding: 4px 10px;
    box-shadow: none;
    text-shadow: none;
}

button:hover,
.button:hover {
    border-color: @rice_accent;
    color: @rice_accent;
}

button:active,
button:checked,
button:focus,
.button:active,
.button:checked,
.button:focus {
    background-color: @rice_accent;
    color: @rice_bg;
    border-color: @rice_accent;
}

entry,
.entry,
textview,
searchbar entry {
    background-color: @rice_bg_alt;
    color: @rice_fg;
    border: 1px solid alpha(@rice_fg_dim, 0.45);
    border-radius: 6px;
    box-shadow: none;
}

entry:focus,
textview:focus {
    border-color: @rice_accent;
}

menu,
.menu {
    border: 1px solid @rice_accent;
    border-radius: 8px;
    padding: 4px;
}

menuitem,
menu menuitem {
    background-color: transparent;
    color: @rice_fg;
    padding: 5px 10px;
    border-radius: 4px;
}

menuitem:hover,
menuitem:selected {
    background-color: @rice_accent;
    color: @rice_bg;
}

.notebook tab {
    background-color: @rice_bg;
    color: @rice_fg_dim;
    border: 1px solid transparent;
}

.notebook tab:active {
    background-color: @rice_bg_alt;
    color: @rice_accent;
    border-color: @rice_accent;
    border-radius: 6px 6px 0 0;
}

scale trough,
progressbar trough {
    background-color: @rice_bg_alt;
    border-radius: 4px;
}

scale highlight,
progressbar progress {
    background-color: @rice_accent;
    border-radius: 4px;
}
CSS

# Install rice status icons (used by nm-applet tray).
# GTK resolves icon themes from ~/.local/share/icons (and XDG data dirs), not ~/.config/icons.
src_icons="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/icons/rice-status"
icon_dest="${XDG_DATA_HOME:-$HOME/.local/share}/icons/rice-status"
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/icons"
if [ -d "$src_icons" ]; then
  rm -rf "$icon_dest"
  cp -rL "$src_icons" "$icon_dest"
elif [ -d "$root/icons/rice-status" ]; then
  rm -rf "$icon_dest"
  cp -rL "$root/icons/rice-status" "$icon_dest"
fi
# Recolor the custom status icons to the active theme (SVG templates use matrix defaults)
if [ -d "$icon_dest" ]; then
  find "$icon_dest" -type f -name '*.svg' -exec sed -i \
    -e "s/#00ff41/$ACCENT/g" \
    -e "s/#ff2b4a/$URGENT/g" {} +
fi

cat > "$root/gtk-3.0/settings.ini" <<INI
# Generated by scripts/apply-theme.sh — theme: $NAME
[Settings]
gtk-application-prefer-dark-theme=1
gtk-theme-name=Adwaita
gtk-icon-theme-name=rice-status
gtk-icon-sizes=gtk-status-icon-size=20,20:gtk-menu=16,16:gtk-button=16,16:gtk-small-toolbar=16,16:gtk-large-toolbar=24,24:gtk-dnd=32,32:gtk-dialog=48,48
gtk-font-name=JetBrainsMono Nerd Font Mono 11
INI

# Some sessions use an XSettings/GSettings daemon that overrides settings.ini.
if command -v gsettings >/dev/null 2>&1; then
  gsettings set org.gnome.desktop.interface icon-theme rice-status >/dev/null 2>&1 || true
fi

printf '%s\n' "$NAME" > "$root/themes/current"

# Refresh an already-installed greeter (never prompt for a password from Rofi)
if [ "${RICE_GREETER_NO_INSTALL:-0}" != "1" ] && \
   { [ -f /etc/lightdm/lightdm-gtk-greeter.conf.d/99-rice.conf ] || [ -d /usr/share/themes/rice-greeter ]; }; then
  if [ "$(id -u)" -eq 0 ] || sudo -n true 2>/dev/null; then
    "$root/scripts/install-greeter.sh" >/dev/null 2>&1 || true
  elif command -v notify-send >/dev/null 2>&1; then
    notify-send "Greeter theme updated" "Run $root/scripts/install-greeter.sh to apply it to the login screen." || true
  else
    printf 'Greeter theme updated; run %s/scripts/install-greeter.sh to apply it to the login screen.\n' "$root"
  fi
fi

# reload running apps (best-effort)
# nm-applet is a GTK3 app and caches icons/styles; kill it before i3 restart so the
# exec_always rule starts a single fresh instance that picks up the new theme.
pkill -x nm-applet >/dev/null 2>&1 || true

# restart i3 in place so i3/polybar/picom pick up the new theme
# (i3 config also relaunches polybar and nm-applet via exec_always)
i3-msg restart >/dev/null 2>&1 || true
# alacritty picks up live on new windows; nvim/opencode pick up on next start
