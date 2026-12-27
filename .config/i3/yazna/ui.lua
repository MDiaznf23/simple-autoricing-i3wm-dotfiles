-- ui.lua — bahasa desain semua panel. Ubah di sini, semuanya ikut.
--   latar     gelap atau terang dengan rona wallpaper, pekat hanya di pojok kiri atas
--   kartu     U.tile di atas latar; sudutnya mengikuti radius panel
--   aktif     warna utama (primary). Item aktif melebar menjadi kapsul berlabel: lihat U.pill
local y = yazna
local T = require "tema"
local U = {}

-- satu nilai untuk semuanya, sama dengan corner-radius picom (Settings > Appearance > Corners)
U.PANEL = require("pilihan").radius
U.CARD, U.ROW = math.max(6, U.PANEL - 3), math.max(5, U.PANEL - 5)

-- Warna wallpaper yang terasa, tanpa mengganggu teks:
--   U.base   latar. Gelap-terangnya milik surface, ronanya ditarik ke warna wallpaper
--   U.glow   warna pekat di pojok kiri atas, dan jauh lebih tipis di kanan bawah
--   U.power  kekuatannya. Diturunkan sendiri sampai teks kecil tetap punya kontras 4,5:1 di titik paling pekat
local function light(hex)                 -- luminans relatif (WCAG)
  local r = 0
  for i, k in ipairs { 0.2126, 0.7152, 0.0722 } do
    local v = tonumber(hex:sub(i * 2, i * 2 + 1), 16) / 255
    r = r + k * (v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4)
  end
  return r
end
local function contrast(a, b)
  a, b = light(a), light(b)
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end
U.contrast = contrast
U.base = T.pick(y.mix(T.surface_container_lowest, T.on_primary, 0.3), y.mix(T.surface, T.primary_fixed, 0.3))
U.glow = T.pick(y.mix(T.on_primary, T.primary_container, 0.55), T.primary_fixed_dim)
U.power = 0.95
while U.power > 0.1 and contrast(y.mix(U.base, U.glow, U.power), T.on_surface_variant) < 4.5 do U.power = U.power - 0.05 end
-- kartu di atas latar: cukup rapat supaya gradasinya tidak lewat di belakang teks kecil
U.plate = y.alpha(y.mix(U.base, T.on_surface, T.pick(0.075, 0.05)), T.pick(0.72, 0.66))
U.tile, U.tile_hover = y.alpha(T.on_surface, T.pick(0.055, 0.05)), y.alpha(T.on_surface, T.pick(0.11, 0.1))
U.active, U.on_active, U.clear = T.primary, T.on_primary, "#00000000"
U.soft, U.on_soft = y.alpha(T.primary, T.pick(0.2, 0.16)), T.on_surface         -- terpilih, tapi tidak perlu menonjol
U.muted, U.edge = T.on_surface_variant, y.alpha(T.outline_variant, 0.7)

-- kutip untuk shell. Pakai ini untuk apa pun yang bukan tulisanmu sendiri (SSID, nama file, ...)
function U.q(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
function U.notify(title, body) y.exec("notify-send " .. U.q(title) .. " " .. U.q(body or "")) end
-- yazna lock dengan lock.lua di folder ini; lalu = perintah sesudah layar terkunci
function U.lock(lalu) y.exec("yazna lock -c " .. U.q(CONFIG_DIR .. "/lock.lua") .. (lalu and " && " .. lalu or "")) end
function U.user() local n = os.getenv("USER") or "user"; return n:sub(1, 1):upper() .. n:sub(2) end

---------------------------------------------------------------- latar
-- linear-gradient CSS: sudut dalam derajat, warna berjarak rata, sudut membulat, garis tepi
function U.gradient(deg, stops, radius, border)
  return y.canvas { draw = function(c, w, h)
    local a = math.rad(deg)
    local dx, dy = math.sin(a), -math.cos(a)
    local half = (math.abs(w * dx) + math.abs(h * dy)) / 2
    c:linear(w / 2 - dx * half, h / 2 - dy * half, w / 2 + dx * half, h / 2 + dy * half, unpack(stops))
    c:rrect(0, 0, w, h, radius or 0):fill()
    if border then c:color(border):line_width(1):rrect(0.5, 0.5, w - 1, h - 1, math.max(0, (radius or 0) - 0.5)):stroke() end
  end }
end
-- cut = sisi yang menempel ke tepi layar ("top", "bottom", "left", "right"): sudutnya tidak dibulatkan
local function glow(k) return y.alpha(U.glow, U.power * k) end
local HOT, WARM, COOL, NONE = glow(1), glow(0.42), glow(0.34), glow(0)
function U.sheet(radius, cut)
  local r = radius or U.PANEL
  return y.canvas { draw = function(c, w, h)
    local x0, y0 = cut == "left" and -r or 0, cut == "top" and -r or 0
    local ww = w + ((cut == "left" or cut == "right") and r or 0)
    local hh = h + ((cut == "top" or cut == "bottom") and r or 0)
    c:color(U.base):rrect(x0, y0, ww, hh, r):fill()
    local far = math.max(160, math.min(420, math.max(w, h) * 0.75))
    c:radial(0, 0, far, HOT, WARM, glow(0.12), NONE):rrect(x0, y0, ww, hh, r):fill()
    c:radial(w, h, far, COOL, glow(0.1), NONE):rrect(x0, y0, ww, hh, r):fill()
    c:color(U.edge):line_width(1):rrect(x0 + 0.5, y0 + 0.5, ww - 1, hh - 1, r - 0.5):stroke()
  end }
end
-- kotak panel. Isinya sama seperti y.column (atau dir = "row")
function U.card(p)
  local width, height, radius = p.width, p.height, p.radius or U.PANEL
  p.width, p.height, p.radius = nil, nil, nil
  return y.stack { radius = radius, clip = true, width = width, height = height, U.sheet(radius), y.column(p) }
end
-- popup di samping bar, di sisi yang sama dengan modulnya (lihat tata.lua)
function U.corner(id, p) return require("tata").popup(id, p) end

---------------------------------------------------------------- potongan
-- ikon SVG dari folder icons/, diwarnai fg. name boleh fungsi. Mau ganti gambarnya? Timpa icons/<nama>.svg
function U.icon(name, size, fg) return y.svg(name, size or 18, { fg = fg or T.on_surface }) end
function U.text(s, size, p) p = p or {}; p.text, p.size = s, size; return y.text(p) end
function U.note(s, size, p) p = p or {}; p.fg = p.fg or U.muted; return U.text(s, size or 11, p) end
function U.line() return y.box { height = 1, bg = U.edge } end

-- judul panel: teks besar, keterangan kecil di bawahnya, lalu tombol-tombol di kanan. left = tombol di kiri (opsional)
function U.header(title, note, left, ...)
  return y.row { height = 42, padding = { 0, 0, 0, left and 0 or 4 }, gap = 8, left,
    y.column { grow = 1, gap = 2, U.text(title, 17, { weight = "bold" }), note and U.note(note, 11, { max_width = 220 }) }, ... }
end
function U.round(icon, fn, tip, on, size)
  size = size or 36
  local function lit() return on and on() end
  return y.row { width = size, height = size, radius = size / 2, justify = "center", transition = 140, tooltip = tip, on_click = fn,
    bg = function() return lit() and U.active or U.tile end, hover = { bg = function() return lit() and U.active or U.tile_hover end },
    U.icon(icon, math.floor(size / 2), function() return lit() and U.on_active or T.on_surface end) }
end
function U.icon_button(name, size, fn, tip)
  return y.row { width = size + 14, height = size + 14, radius = (size + 14) / 2, bg = U.clear, hover = { bg = U.tile_hover }, transition = 120,
    justify = "center", tooltip = tip, on_click = fn, U.icon(name, size, U.muted) }
end
function U.switch(on, fn)
  return y.stack { width = 44, height = 24, radius = 12, transition = 160, on_click = fn,
    bg = function() return on() and U.active or T.surface_container_highest end,
    y.box { y = 4, height = 16, width = 16, radius = 8, transition = 160, bg = function() return on() and U.on_active or T.outline end,
      x = function() return on() and 24 or 4 end } }
end
-- tombol berlabel
function U.button(text, fn, p)
  p = p or {}
  local on = p.on or function() return false end
  return y.row { height = p.height or 32, width = p.width, grow = p.grow, radius = (p.height or 32) / 2, padding = { 0, p.pad or 14 }, gap = 7, justify = "center", transition = 120, on_click = fn, tooltip = p.tip,
    bg = function() return on() and U.active or p.danger and T.error_container or U.tile end, hover = { bg = function() return on() and U.active or p.danger and T.error_container or U.tile_hover end },
    p.icon and U.icon(p.icon, 15, function() return on() and U.on_active or T.on_surface end) or false,
    U.text(text, 11, { weight = "bold", fg = function() return on() and U.on_active or p.danger and T.on_error_container or T.on_surface end }) }
end
-- pilihan berjajar dalam satu kapsul: { { nilai, label }, ... }
function U.segment(options, get, set)
  local r = { height = 34, radius = 17, padding = 3, gap = 2, bg = U.tile }
  for i, o in ipairs(options) do r[i] = U.button(o[2], function() if get() ~= o[1] then set(o[1]) end end, { height = 28, on = function() return get() == o[1] end }) end
  for i in ipairs(options) do r[i]:set("min_width", 44) end
  return y.row(r)
end
-- ciri khas desain ini: ikon saja, dan melebar dengan label saat aktif
function U.pill(icon, label, on, fn, size)
  size = size or 38
  return y.row { height = size, radius = size / 2, padding = { 0, math.floor((size - 18) / 2) }, gap = 8, transition = 150, on_click = fn, tooltip = function() return not on() and label or "" end,
    bg = function() return on() and U.active or U.clear end, hover = { bg = function() return on() and U.active or U.tile_hover end },
    U.icon(icon, 18, function() return on() and U.on_active or U.muted end),
    U.text(label, 12, { weight = "bold", fg = U.on_active, visible = on }) }
end
-- bilah tebal dengan ikon di dalamnya; klik ikon = press (misalnya mute)
function U.slider(icon, value, change, press)
  local SIZE = 42
  local function set(v) change(math.max(0, math.min(1, v))) end
  return y.stack { grow = 1, height = SIZE, radius = SIZE / 2, clip = true, bg = U.tile, cursor = "hand",
    on_drag = function(e) set((e.x - SIZE / 2) / (e.w - SIZE)) end, on_scroll = function(e) set((value() or 0) + e.dir * 0.05) end,
    y.canvas { draw = function(c, w, h) c:color(U.active):rrect(0, 0, SIZE + (w - SIZE) * math.min(1, value() or 0), h, SIZE / 2):fill() end },
    y.row { place = "left", width = SIZE, height = SIZE, justify = "center", on_click = press, U.icon(icon, 19, U.on_active) },
    y.row { place = "right", padding = { 0, 16 }, U.text(function() return math.floor((value() or 0) * 100 + 0.5) .. "%" end, 11, { weight = "bold",
      fg = function() return (value() or 0) > 0.86 and U.on_active or T.on_surface end }) } }
end
function U.empty(icon, title, note, height)
  return y.column { height = height or 200, justify = "center", align = "center", gap = 10, U.icon(icon, 36, T.outline_variant),
    U.text(title, 12, { weight = "bold", fg = U.muted }), note and U.note(note, 11) }
end
function U.app_icon(name, size, p) return y.icon(y.icon_path(name, size) and name or "application-x-executable", size, p) end
U.menu_style = { width = 200, bg = T.surface_container_high, fg = T.on_surface, hover = T.surface_container_highest, border = U.edge, radius = U.CARD }

return U
