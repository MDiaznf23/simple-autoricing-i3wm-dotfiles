#!/bin/bash
# Pakai alacritty-dark/light.toml yang sama, tapi warnanya diambil dari warnaza.
term_dir="$HOME/.config/alacritty"
sed "s|~/.cache/m3-colors/colors-alacritty.toml|~/.cache/warnaza/alacritty-colors-$WARNAZA_MODE.toml|" \
    "$term_dir/alacritty-$WARNAZA_MODE.toml" > "$term_dir/alacritty.toml"
