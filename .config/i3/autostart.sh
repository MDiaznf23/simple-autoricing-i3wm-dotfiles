#!/bin/bash
# Autostart script for i3

# 1. System Settings 
setxkbmap -layout "us,ru" -option "grp:win_space_toggle" &

# 2. Wallpaper
~/.fehbg &

# 3. Compositor 
killall -q picom compton xcompmgr
while pgrep -x picom >/dev/null || pgrep -x compton >/dev/null || pgrep -x xcompmgr >/dev/null; do
    sleep 0.1
done

if command -v picom &> /dev/null; then
    picom &
elif command -v compton &> /dev/null; then
    compton &
fi

# 4. Settings Daemon
pgrep -x xsettingsd > /dev/null || xsettingsd &

# 5. Yazna: bar, dock, notifications, popups. It survives an i3 restart, so start it only once.
pgrep -x yazna > /dev/null || yazna -c ~/.config/i3/yazna/config.lua &
