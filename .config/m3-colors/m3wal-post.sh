#!/bin/bash
# Runs after m3wal, and after warnaza through warnaza-post.sh: tells open apps to load the new colors.

XS="$HOME/.config/xsettingsd"
MODE=$(jq -r .mode "$HOME/.cache/yazna/colors.json" 2>/dev/null)
[ "$MODE" = "light" ] || MODE="dark"
ICONS=$(sed -n 's/^Net\/IconThemeName "\(.*\)"/\1/p' "$XS/xsettingsd-$MODE.conf")

# ── i3: window borders ──────────────────────────────────────────────────────
i3-msg reload >/dev/null 2>&1 &

# ── Neovim base46, in the background ────────────────────────────────────────
command -v nvim >/dev/null && setsid nvim --headless -c "lua require('base46').compile()" -c "qa" >/dev/null 2>&1 </dev/null &

# ── GTK apps ────────────────────────────────────────────────────────────────
# The theme is always called FlatColor, so open apps would not notice new colors.
# Switch to FlatColor-2 for a moment, then back. It is a link to the same theme, so nothing flashes
# and Firefox cannot get stuck on the colors of another theme.
ln -sfn FlatColor "$HOME/.local/share/themes/FlatColor-2"
xsettings() { cat > "$XS/xsettingsd.conf"; pkill -HUP -x xsettingsd; }
if pgrep -x xsettingsd >/dev/null; then
    sed 's/^Net\/ThemeName .*/Net\/ThemeName "FlatColor-2"/' "$XS/xsettingsd-$MODE.conf" | xsettings
    sleep 0.2
    xsettings < "$XS/xsettingsd-$MODE.conf"
else
    cp "$XS/xsettingsd-$MODE.conf" "$XS/xsettingsd.conf"
    setsid xsettingsd >/dev/null 2>&1 </dev/null &
fi

# ── Firefox and other apps that ask the desktop portal: dark or light ───────
gsettings set org.gnome.desktop.interface color-scheme "prefer-$MODE"
gsettings set org.gnome.desktop.interface gtk-theme "FlatColor"
[ -n "$ICONS" ] && gsettings set org.gnome.desktop.interface icon-theme "$ICONS"

# ── Dolphin reads its colors only at startup ────────────────────────────────
pkill -x dolphin 2>/dev/null && notify-send -a Dolphin "Dolphin was closed" "Open it again to see the new colors"

exit 0
