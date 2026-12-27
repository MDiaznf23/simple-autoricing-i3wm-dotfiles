-- pengaturan.lua — hal-hal yang paling mungkin kamu ubah.
local HOME = os.getenv("HOME")
return {
  kota = "Purwakarta", lat = -6.55694, lon = 107.44333,     -- cuaca (open-meteo)
  wallpaper = HOME .. "/Pictures/Wallpapers",
  foto = CONFIG_DIR .. "/assets/profile.jpg",
  sampul = CONFIG_DIR .. "/assets/default-cover.jpg",      -- saat lagu tidak punya gambar
  color_picker = "gpick",
  malam_terang = 0.9,                                      -- kecerahan saat night mode; suhunya diatur dari Settings
  -- isi awal dock (nama file .desktop). Selanjutnya diatur dari start menu atau Settings > Dock.
  dock = { "steam", "com.github.wwmm.easyeffects", "PCSX2", "discord", "org.mozilla.Thunderbird", "org.telegram.desktop", "koodo-reader",
    "onlyoffice-desktopeditors", "Zoom" },
}
