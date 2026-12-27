-- panel/media.lua — pemutar musik/video yang sedang aktif (MPRIS).   yazna msg media
-- Geser bilah untuk pindah posisi. Klik nama pemutar untuk memilih yang lain, bila ada lebih dari satu.
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local m = y.media
local WIDTH = 350

local function time(s)
  s = math.max(0, math.floor(s))
  if s >= 3600 then return ("%d:%02d:%02d"):format(s / 3600, s / 60 % 60, s % 60) end
  return ("%d:%02d"):format(s / 60, s % 60)
end
local function current() for _, p in ipairs(m.players) do if p.active then return p end end end
local function name_of(p) local a = y.window_app(p.label); return a and a.name or p.label:sub(1, 1):upper() .. p.label:sub(2) end

local switcher = y.menu(function()
  local r = {}
  for i, p in ipairs(m.players) do r[i] = { name_of(p), function() m.select(p.name) end, check = p.active } end
  return r
end, { style = U.menu_style })

-- ukuran asli gambar, dibaca dari kepala file PNG atau JPEG
local function size_of(path)
  local f = path and io.open(path, "rb")
  if not f then return end
  local d = f:read(65536) or ""
  f:close()
  local function n(i, len) local v = 0; for k = i, i + len - 1 do v = v * 256 + (d:byte(k) or 0) end return v end
  if d:sub(2, 4) == "PNG" then return n(17, 4), n(21, 4) end
  if d:sub(1, 2) ~= "\255\216" then return end
  local i = 3
  while i + 9 <= #d and d:byte(i) == 255 do
    local m = d:byte(i + 1)
    if m >= 0xC0 and m <= 0xCF and m ~= 0xC4 and m ~= 0xC8 and m ~= 0xCC then return n(i + 7, 2), n(i + 5, 2) end
    i = i + 2 + n(i + 2, 2)
  end
end
-- Satu gambar, tidak pernah ditarik jauh dari ukuran aslinya: browser sering hanya memberi gambar kecil, dan kalau diperbesar jadi buram.
local function art(maxw, maxh)
  local src = m.art or S.sampul
  local iw, ih = size_of(src)
  if not iw or iw == 0 or ih == 0 then iw, ih = 1, 1 end
  local k = math.min(maxw / iw, maxh / ih)
  return y.image { width = math.floor(iw * k + 0.5), height = math.floor(ih * k + 0.5), radius = U.ROW, fit = "cover", src = src }
end
-- judul panjang dipecah jadi dua baris per kata; sisanya diakhiri "…"
local function two_lines(text, chars)
  local first, rest = "", ""
  for w in text:gmatch("%S+") do
    if rest == "" and (first == "" or #first + #w < chars) then first = first == "" and w or first .. " " .. w else rest = rest == "" and w or rest .. " " .. w end
  end
  return first, rest
end
-- gambar di kiri, judul di kanan
local function cover()
  local many = function() return #m.players > 1 end
  return y.row { gap = 14, children = function()
    local title = (m.title or "") ~= "" and m.title or "Unknown title"
    local first, rest = two_lines(title, 20)
    return { art(136, 84),
      y.column { grow = 1, gap = 3,
        y.row { gap = 4, on_click = function(e) if many() then switcher:toggle(e.node) end end,
          U.note(function() local p = current(); return p and name_of(p) or "" end, 11, { max_width = 130 }), y.row { visible = many, U.icon("chevron-down", 14, U.muted) } },
        U.text(first, 14, { weight = "bold" }), rest ~= "" and U.text(rest, 14, { weight = "bold" }) or false,
        U.note(function() return m.artist or "" end, 12, { visible = function() return (m.artist or "") ~= "" end }) } }
  end }
end
local function skip(icon, fn) return U.round(icon, function() fn() end, nil, nil, 42) end

local function player(pos)
  local length = m.length > 0
  return y.column { padding = 18, gap = 16, cover(),
    length and y.column { gap = 5,
      m.seekable and y.slider { value = function() return pos.at / m.length end, knob = 12, thickness = 5, height = 14, bg = U.tile_hover, fg = T.primary,
          on_change = function(v) pos.at = v * m.length end, on_done = function(v) m.seek(v * m.length) end, on_scroll = function() end }
        or y.bar { height = 5, radius = 2.5, bg = U.tile_hover, fg = T.primary, value = function() return pos.at / m.length end },
      y.row { U.note(function() return time(pos.at) end, 10), y.spacer(), U.note(function() return time(m.length) end, 10) } } or false,
    y.row { justify = "center", gap = 12, skip("previous", m.previous),
      y.row { width = 88, height = 48, radius = 24, justify = "center", bg = U.active, transition = 120, hover = { bg = y.mix(U.active, T.on_surface, 0.15) },
        on_click = function() m.toggle() end, U.icon(function() return m.playing and "pause" or "play" end, 26, U.on_active) },
      skip("next", m.next) } }
end

local panel = U.corner("media", { build = function()
  local pos = y.state { at = 0 }
  local function sync() m.position(function(s) pos.at = s end) end
  y.effect(function() local _ = m.title, m.player, m.playing; sync() end)
  y.every(1, function() if m.playing then sync() end end)
  return U.card { width = WIDTH, children = function()
    return { m.player and player(pos) or U.empty("music", "Nothing playing", "Play something and it shows up here", 170) }
  end }
end })
y.on("media", function() panel:toggle() end)
return panel
