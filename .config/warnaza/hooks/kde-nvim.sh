#!/bin/bash
# KDE, qt6ct, dan Neovim: pilih versi gelap atau terang
C="$HOME/.cache/warnaza"; M="$WARNAZA_MODE"
mkdir -p "$HOME/.config/qt6ct/colors" "$HOME/.local/share/color-schemes" "$HOME/.config/nvim/lua/themes"
cp "$C/kde-$M.colors" "$HOME/.config/qt6ct/colors/material3.colors"
cp "$C/kde-$M.colors" "$HOME/.local/share/color-schemes/Material3.colors"
cp "$C/kdeglobals-$M" "$HOME/.config/kdeglobals"
cp "$C/colors-nvim-$M.lua" "$HOME/.config/nvim/lua/themes/material3.lua"
