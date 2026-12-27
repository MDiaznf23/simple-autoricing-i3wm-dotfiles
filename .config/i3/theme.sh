#!/bin/bash
# Saat login: pasang lagi wallpaper terakhir dengan mesin warna terakhir (m3wal atau warnaza).
# Kalau laptopnya juga memakai Wayland: pasang config warna milik X11 dulu, baru mesinnya dijalankan
[ -x "$HOME/m3-colors-switch.sh" ] && "$HOME/m3-colors-switch.sh"

F="$HOME/.cache/yazna/colors.json"
W=$(jq -r '.wallpaper // empty' "$F" 2>/dev/null)
[ -f "$W" ] || W=$(readlink -f "$HOME/.config/m3-colors/current_wallpaper")
[ -f "$W" ] || exit 0
M=m3wal
jq -e '.colors.dark0' "$F" >/dev/null 2>&1 && command -v warnaza >/dev/null && M=warnaza
exec "$M" "$W"
