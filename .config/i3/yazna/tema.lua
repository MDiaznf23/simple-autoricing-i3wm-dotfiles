-- tema.lua — warna dari wallpaper, dibuat oleh m3wal atau warnaza (yang terakhir dijalankan).
-- Keduanya menyalin hasilnya ke ~/.cache/yazna/colors.json lewat deploy.json masing-masing.
-- T.engine = "m3wal" atau "warnaza", T.wallpaper = gambar yang sedang dipakai.
-- T.primary, T.surface_container_low, T.on_secondary_fixed, ... ; T.dark = mode gelap?
-- T.pick(gelap, terang) memilih warna sesuai mode, seperti pasangan *-dark.scss / *-light.scss dulu.
local y = yazna
local HOME = os.getenv("HOME")
local FILE = HOME .. "/.cache/yazna/colors.json"
if not y.files(HOME .. "/.cache/yazna") then os.execute("mkdir -p \"$HOME/.cache/yazna\"") end      -- harus ada supaya bisa dipantau

-- dipakai sampai m3wal pertama kali dijalankan
local T = {
  primary = "#b8c7e4", on_primary = "#223148", primary_container = "#4d5c75", on_primary_container = "#c5d4f2",
  primary_fixed = "#d5e3ff", primary_fixed_dim = "#b8c7e4", on_primary_fixed = "#0b1c32", on_primary_fixed_variant = "#38475f",
  secondary = "#c1c6d3", on_secondary = "#2b313a", secondary_container = "#444954", on_secondary_container = "#b3b8c5",
  secondary_fixed = "#dee2f0", secondary_fixed_dim = "#c1c6d3", on_secondary_fixed = "#161c25", on_secondary_fixed_variant = "#414751",
  tertiary = "#ecbd9b", on_tertiary = "#462a11", tertiary_container = "#775438", on_tertiary_container = "#facba7",
  error = "#ffb4ab", on_error = "#690005", error_container = "#93000a", on_error_container = "#ffdad6",
  surface = "#131315", on_surface = "#e4e2e4", surface_variant = "#44474d", on_surface_variant = "#c5c6cd",
  surface_dim = "#131315", surface_bright = "#39393b", surface_container_lowest = "#0d0e10", surface_container_low = "#1b1b1d",
  surface_container = "#1f1f21", surface_container_high = "#292a2c", surface_container_highest = "#343536",
  outline = "#8e9097", outline_variant = "#44474d", inverse_primary = "#505f78",
}
local mode = "dark"

-- warnaza memberi 32 warna asli gambar (dark0-10, mid0-10, light0-9), bukan peran seperti Material 3.
-- Di sini tiap peran memilih salah satunya. Merah untuk peringatan tetap merah, apa pun gambarnya.
local function warnaza(c, dark)
  -- warna paling berwarna di antara nama-nama ini
  local function vivid(...)
    local best, top
    for _, n in ipairs { ... } do
      local h = c[n]
      local a, b, d = tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16)
      local v = math.max(a, b, d) - math.min(a, b, d)
      if not top or v > top then best, top = h, v end
    end
    return best
  end
  -- yang pertama cukup terbaca di atas bg; kalau tidak ada, yang paling kontras
  local function lum(h)
    local r = 0
    for i, k in ipairs { 0.2126, 0.7152, 0.0722 } do
      local v = tonumber(h:sub(i * 2, i * 2 + 1), 16) / 255
      r = r + k * (v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4)
    end
    return r
  end
  local function ratio(a, b)
    a, b = lum(a), lum(b)
    return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
  end
  local function clear(bg, min, ...)
    local best, top = nil, 0
    for _, n in ipairs { ... } do
      local h = c[n] or n
      local v = ratio(h, bg)
      if v >= min then return h end
      if v > top then best, top = h, v end
    end
    return best
  end
  if dark then
    local primary = vivid("mid10", "light0", "light1", "light2")
    return {
      primary = primary, on_primary = clear(primary, 5.5, vivid("dark3", "dark4", "dark5"), "dark3", "dark1", "dark0", "light9"),
      primary_container = vivid("dark8", "dark9", "dark10"), on_primary_container = c.light5,
      primary_fixed = c.light4, primary_fixed_dim = c.light1, on_primary_fixed = vivid("dark2", "dark3"), on_primary_fixed_variant = c.dark8,
      secondary = c.mid8, on_secondary = c.dark6, secondary_container = c.dark8, on_secondary_container = c.light4,
      secondary_fixed = c.light3, secondary_fixed_dim = c.light0, on_secondary_fixed = c.dark2, on_secondary_fixed_variant = c.dark7,
      tertiary = vivid("mid7", "mid8", "light0", "light2"), on_tertiary = c.dark3, tertiary_container = c.dark9, on_tertiary_container = c.light4,
      error = "#ffb4ab", on_error = "#690005", error_container = "#93000a", on_error_container = "#ffdad6",
      surface = c.dark0, on_surface = clear(c.dark4, 7, "light6", "light7", "light8", "light9"), surface_variant = c.dark7, on_surface_variant = clear(c.dark4, 6, "light1", "light2", "light3", "light4", "light5", "light6"),
      surface_dim = c.dark0, surface_bright = c.dark8, surface_container_lowest = c.dark0, surface_container_low = c.dark2,
      surface_container = c.dark3, surface_container_high = c.dark4, surface_container_highest = c.dark6,
      outline = c.mid6, outline_variant = c.dark8, inverse_primary = c.mid1,
    }
  end
  local primary = vivid("dark9", "dark10", "mid0", "mid1")
  if ratio(primary, c.light9) < 4.6 then primary = vivid("dark7", "dark8", "dark9") end
  return {
    primary = primary, on_primary = clear(primary, 5.5, "light9", "light8", "dark0"),
    primary_container = c.light2, on_primary_container = c.dark3,
    primary_fixed = vivid("light4", "light5"), primary_fixed_dim = c.light1, on_primary_fixed = c.dark2, on_primary_fixed_variant = c.dark8,
    secondary = c.mid2, on_secondary = c.light9, secondary_container = c.light3, on_secondary_container = c.dark3,
    secondary_fixed = c.light5, secondary_fixed_dim = c.light4, on_secondary_fixed = c.dark1, on_secondary_fixed_variant = c.dark7,
    tertiary = vivid("mid1", "mid2", "mid3"), on_tertiary = c.light9, tertiary_container = c.light1, on_tertiary_container = c.dark2,
    error = "#ba1a1a", on_error = "#ffffff", error_container = "#ffdad6", on_error_container = "#410002",
    surface = c.light8, on_surface = c.dark2, surface_variant = c.light4, on_surface_variant = clear(c.light5, 6, "dark8", "dark6", "dark4", "dark2"),
    surface_dim = c.light5, surface_bright = c.light9, surface_container_lowest = c.light9, surface_container_low = c.light8,
    surface_container = c.light7, surface_container_high = c.light6, surface_container_highest = c.light5,
    outline = c.mid3, outline_variant = c.light2, inverse_primary = c.light1,
  }
end

T.engine = "m3wal"
local raw = y.read(FILE) or y.read(HOME .. "/.cache/m3-colors/colors.json")      -- yang kedua: belum pernah disalin
local data = raw and y.json.decode(raw)
if data and data.colors then
  mode, T.wallpaper = data.mode or mode, data.wallpaper
  if data.colors.dark0 then
    T.engine = "warnaza"
    for k, v in pairs(warnaza(data.colors, mode ~= "light")) do T[k] = v end
  end
  for k, v in pairs(data.colors) do
    -- m3onPrimaryFixed -> on_primary_fixed
    local n = k:match("^m3(.+)")
    if n and type(v) == "string" and v:match("^#%x+$") then
      T[n:gsub("(%u)", "_%1"):gsub("^_", ""):lower()] = v
    end
  end
end

T.dark = mode ~= "light"
function T.pick(d, l) if T.dark then return d end return l end
local MONO = "JetBrainsMono Nerd Font,JetBrains Mono Nerd Font,JetBrains Mono,monospace"
T.font = require("pilihan").font == "Inter" and "Inter,Noto Sans,sans-serif" or MONO

-- m3wal atau warnaza selesai -> muat ulang, hanya bila isinya benar-benar berubah
function T.follow()
  y.watch(FILE, function()
    local now = y.read(FILE)
    if now and now ~= raw and y.json.decode(now) then y.reload() end
  end)
end

return T
