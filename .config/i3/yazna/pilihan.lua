-- pilihan.lua — pilihan dari jendela Settings yang bukan milik config-dotfiles. Tersimpan di ~/.local/state/yazna/look-i3.json.
return yazna.persist("look-i3", {
  font = "Inter",                -- "Inter" atau "JetBrains Mono"
  radius = 14,                   -- sudut panel dan window; dipasang juga ke picom.conf
  dock_style = "floating",       -- "attached" (menempel di tepi) atau "floating"
  dock_side = "bottom",          -- "bottom", "left", "right"
  dock_size = 2,                 -- 1 kecil, 2 sedang, 3 besar
  dock_label = true,             -- aplikasi yang sedang dipakai menampilkan namanya
  volume_step = 1, brightness_step = 1,      -- persen setiap tombol ditekan
  clock_12h = false, clock_seconds = false,  -- jam di bar, lihat jam.lua
  clock_date = false,            -- "none", "short", "long", "number", "custom"; false = bawaan gaya barnya
  clock_custom = "%A %d %b",     -- dipakai saat "custom", format strftime
  clock_mark = "line",           -- batas jam dan tanggal: "line", "dot", "none"
  clock_date_first = false,
  updates = true,                -- periksa pembaruan dotfiles sehari sekali
  night = 3400,                  -- suhu night mode (Kelvin)
})
