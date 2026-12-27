#!/bin/bash
# Garis tepi window i3 memakai nama warna m3wal (i3wm.m3primary dst.). Di sini nama itu diisi warna warnaza.
F="$HOME/.cache/yazna/colors.json"
warna() { jq -r ".colors.$1" "$F"; }
paling_berwarna() {   # yang paling pekat di antara nama-nama ini
    local best top=-1 n h r g b hi lo
    for n in "$@"; do
        h=$(warna "$n"); r=$((16#${h:1:2})) g=$((16#${h:3:2})) b=$((16#${h:5:2}))
        hi=$((r > g ? r : g)); hi=$((hi > b ? hi : b)); lo=$((r < g ? r : g)); lo=$((lo < b ? lo : b))
        ((hi - lo > top)) && top=$((hi - lo)) best=$h
    done
    echo "$best"
}
if [ "$(jq -r .mode "$F")" = "light" ]; then
    P=$(paling_berwarna dark9 dark10 mid0 mid1) L=$(warna light2) T=$(warna dark8)
else
    P=$(paling_berwarna mid10 light0 light1 light2) L=$(warna dark8) T=$(warna light1)
fi
printf 'i3wm.m3primary: %s\ni3wm.m3outlineVariant: %s\ni3wm.m3onSurfaceVariant: %s\n' "$P" "$L" "$T" | xrdb -merge

# Sisanya sama dengan m3wal: xsettingsd, Neovim, Dolphin, lalu i3 dimuat ulang
exec bash "$HOME/.config/m3-colors/m3wal-post.sh"
