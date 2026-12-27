-- config.lua — Yazna untuk i3. Menggantikan Eww, Dunst, Rofi, dan i3lock.
--   dijalankan dengan:  yazna -c ~/.config/i3/yazna/config.lua
--
--   pengaturan.lua  kota, folder wallpaper, aplikasi di dashboard, ...   <- mulai dari sini
--   dotfiles.lua    MAX_WORKSPACES, ICON_THEME, DOCK_ENABLED, MAX_DOCK_APPS (~/.config/i3/config-dotfiles)
--   pilihan.lua     pilihan dari Settings      tata.lua      gaya bar dan susunan modulnya
--   tema.lua        warna dari m3wal/warnaza  ui.lua        bahasa desain: warna, radius, tombol
--   jam.lua         format jam di bar         pintasan.lua  membaca dan mengubah bindsym di config i3
--   bar.lua         bar                       dock.lua      dock
--   jaringan.lua    WiFi & Bluetooth          cuaca.lua     data cuaca
--   panel/*.lua     tiap popup                lock.lua      layar kunci
--
-- Simpan file mana pun: Yazna memuat ulang sendiri.
local y = yazna
local T, S, D = require "tema", require "pengaturan", require "dotfiles"

y.config { font = T.font, size = 12, fg = T.on_surface, icon_theme = D.ICON_THEME }
function y.tooltip_style(text)
  return y.box { bg = T.inverse_surface or T.surface_container_highest, radius = 9, padding = { 6, 10 }, y.text { text = text, size = 11, fg = T.inverse_on_surface or T.on_surface } }
end

T.follow()
require "bar"
require "dock"
require "panel.launcher"
require "panel.wallpaper"
require "panel.osd"
require "panel.daya"
require "panel.setelan"
require "panel.bantuan"
