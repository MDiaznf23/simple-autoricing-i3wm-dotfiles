-- panel/setelan.lua — jendela Settings: warna, bar, dock, pintasan, perilaku, pembaruan.   yazna msg settings
-- Warna disimpan di config mesinnya sendiri (m3-colors.conf / warnaza.conf), workspace/dock/ikon di config-dotfiles, sisanya di ~/.local/state/yazna. Semua langsung berlaku.
local y = yazna
local T, U, B, D, L, S = require "tema", require "ui", require "tata", require "dotfiles", require "pilihan", require "pengaturan"
local HOME = os.getenv("HOME")
local CONF = { m3wal = HOME .. "/.config/m3-colors/m3-colors.conf", warnaza = HOME .. "/.config/warnaza/warnaza.conf" }
local ENGINES = { { "m3wal", "Material You palette, calculated from the image" }, { "warnaza", "Only colors that really exist in the image" } }
local TABS = { { "Appearance", "palette" }, { "Bar", "bar" }, { "Dock", "dock" }, { "Behavior", "tune" }, { "Shortcuts", "keyboard" }, { "Updates", "refresh" }, { "About", "info" } }
local NOTE = { Appearance = "Color engine, font, and icons", Bar = "Style, position, modules, and the clock", Dock = "Your apps at the edge of the screen", Behavior = "Steps, night mode, and light or dark",
  Shortcuts = "Keys for apps, windows, and workspaces", Updates = "New versions of this desktop", About = "What this desktop is made of" }

-- tetap diingat saat Yazna memuat ulang, supaya jendela terbuka lagi dengan warna baru
local keep = y.persist("settings-i3", { open = false, tab = "Appearance", busy = false, width = 640 }, { disk = false })      -- width: lebar isi, mengikuti jendelanya
local s = y.state { rev = 0, has = { m3wal = true } }
local window

---------------------------------------------------------------- mesin warna
local function read(key) return ("\n" .. (y.read(CONF[T.engine]) or "")):match("\n" .. key .. " *= *([^\n]*)") end
-- jalankan mesin dengan wallpaper sekarang. set = { kunci = nilai } ditulis ke config-nya dulu
local function apply(set, engine, flags)
  engine = engine or T.engine
  if keep.busy or not T.wallpaper then return end
  keep.busy = true
  local cmd = {}
  for k, v in pairs(set or {}) do cmd[#cmd + 1] = "sed -i " .. U.q(("s/^%s *=.*/%s = %s/"):format(k, k, v)) .. " " .. U.q(CONF[engine]) end
  cmd[#cmd + 1] = engine .. " " .. (flags or "") .. " " .. U.q(T.wallpaper) .. " >/dev/null 2>&1"
  -- dilepas dari Yazna (y.exec, bukan y.spawn): Yazna memuat ulang di tengah jalan, dan mesinnya tidak boleh ikut berhenti
  cmd[#cmd + 1] = "yazna msg settings-done >/dev/null 2>&1"
  y.exec(table.concat(cmd, "; "))
end
y.on("settings-done", function() keep.busy, s.rev = false, s.rev + 1 end)
y.spawn("command -v m3wal; command -v warnaza", function(out) s.has = { m3wal = (out or ""):find("m3wal") ~= nil, warnaza = (out or ""):find("warnaza") ~= nil } end)

---------------------------------------------------------------- potongan
local function label(title, note)
  return y.column { grow = 1, gap = 3, U.text(title, 13, { weight = "bold" }), note and U.note(note, 11) or false }
end
-- kelompok: satu kartu berisi beberapa baris
local function group(...)
  local r = { radius = U.CARD, bg = U.plate, padding = { 4, 18 } }
  local n = 0
  for i = 1, select("#", ...) do
    local c = select(i, ...)
    if c then
      if n > 0 then r[#r + 1] = U.line() end
      n = n + 1
      r[#r + 1] = y.column { padding = { 14, 0 }, c }
    end
  end
  return y.column(r)
end
local function row(title, note, ...) return y.row { gap = 16, label(title, note), ... } end
local function range(title, note, min, max, step, get, fmt, set, done)
  local st = y.state { v = get() }
  local function at(f) return min + math.floor(f * (max - min) / step + 0.5) * step end
  return y.column { gap = 12, row(title, note, U.text(function() return fmt:format(st.v) end, 12, { weight = "bold", fg = T.primary })),
    y.slider { height = 18, knob = 16, thickness = 6, bg = U.tile_hover, fg = T.primary, value = function() return (st.v - min) / (max - min) end,
      on_change = function(f) st.v = at(f); if set then set(st.v) end end, on_done = function() if done then done(st.v) end end } }
end
local page = {}

---------------------------------------------------------------- Appearance
local function icon_themes()              -- punya index.theme dengan Directories, jadi bukan tema kursor
  local seen, r = {}, {}
  for _, dir in ipairs { HOME .. "/.local/share/icons", HOME .. "/.icons", "/usr/share/icons" } do
    for _, n in ipairs(y.files(dir) or {}) do
      local index = not seen[n] and n ~= "hicolor" and n ~= "default" and y.read(dir .. "/" .. n .. "/index.theme")
      if index and index:find("\nDirectories=", 1, true) then seen[n] = true; r[#r + 1] = n end
    end
  end
  table.sort(r)
  return r
end
local function corners(v)
  L.radius = v
  -- picom memuat ulang sendiri saat file-nya berubah. Kalau sampai berhenti, dinyalakan lagi.
  y.exec("on=$(pgrep -x picom); sed -i --follow-symlinks 's/^corner-radius *=.*/corner-radius = " .. v .. ";/' ~/.config/picom/picom.conf; "
    .. "sleep 2; [ -z \"$on\" ] || pgrep -x picom >/dev/null || picom")
  y.reload()
end
local function engines()                  -- dua kartu, yang dipakai berwarna penuh
  local r = { gap = 8, uniform = true }
  for i, v in ipairs(ENGINES) do
    local on, has = T.engine == v[1], s.has[v[1]]
    r[i] = y.column { grow = 1, padding = { 14, 16 }, gap = 4, radius = U.ROW, transition = 120, bg = on and U.active or U.tile, hover = { bg = on and U.active or has and U.tile_hover or U.tile },
      on_click = function() if not on and has then apply({ mode = read("mode") or "auto" }, v[1]) end end,
      U.text(v[1], 13, { weight = "bold", fg = on and U.on_active or T.on_surface }),
      U.text(has and v[2] or "Not installed: yay -S " .. v[1], 11, { fg = on and y.alpha(U.on_active, 0.8) or U.muted }) }
  end
  return y.row(r)
end
function page.Appearance()
  local pixel = T.engine == "warnaza"
  local now = (read("variant") or "content"):lower()
  local variants, icons = { columns = 4, gap = 8 }, { columns = 3, gap = 8 }
  for i, v in ipairs { "auto", "content", "vibrant", "expressive", "neutral", "tonalspot", "fidelity", "monochrome" } do
    variants[i] = U.button(v == "tonalspot" and "Tonal spot" or v:sub(1, 1):upper() .. v:sub(2), function() if v ~= now then apply { variant = v } end end, { on = function() return v == now end, height = 36 })
  end
  for i, n in ipairs(icon_themes()) do icons[i] = U.button(n, function() if D.ICON_THEME ~= n then D.set("ICON_THEME", n) end end, { on = function() return D.ICON_THEME == n end, height = 36 }) end
  local swatch = { gap = 6 }
  for i, c in ipairs { T.primary, T.secondary, T.tertiary, T.primary_container, T.surface_container_highest } do swatch[i] = y.box { width = 26, height = 26, radius = 13, bg = c, border = U.edge } end
  return y.column { gap = 14,
    group(row("Wallpaper", (T.wallpaper or "Not set"):match("[^/]*$"), y.row(swatch), U.button("Change", function() require("panel.wallpaper"):open() end, { icon = "wallpaper" })),
      y.column { gap = 12, label("Color engine", "How colors are taken from the wallpaper"), engines() },
      not pixel and y.column { gap = 12, label("Color variant", "How the palette is built from your wallpaper"), y.grid(variants) } or false,
      pixel and range("Bin size", "Lower stays closer to the original pixels", 1, 16, 1, function() return tonumber(read("bin_size")) or 4 end, "%d", nil, function(v) apply({ bin_size = ("%d"):format(v) }, nil, "--no-cache") end) or false,
      pixel and range("Color distance", "Smallest difference in lightness between two colors", 0, 20, 0.5, function() return tonumber(read("delta_min")) or 5 end, "%.1f", nil, function(v) apply({ delta_min = ("%.1f"):format(v) }, nil, "--no-cache") end) or false),
    group(row("Font", "Used in every panel", U.segment({ { "Inter", "Inter" }, { "JetBrains Mono", "JetBrains Mono" } }, function() return L.font end, function(v) L.font = v; y.reload() end)),
      row("Corners", "Panels, the dock, and every window through picom", U.segment({ { 8, "Subtle" }, { 14, "Medium" }, { 20, "Round" } }, function() return L.radius end, corners)),
      y.column { gap = 12, label("Icon theme", "For apps in the dock and the start menu"), #icons > 0 and y.grid(icons) or U.note("No icon themes installed", 11) }) }
end

---------------------------------------------------------------- Bar
local WIDTH, GAP, COL = 640, 8, 154               -- lebar isi, jarak antar kolom, lebar kolom; dihitung ulang di page.Bar
local HEAD, CHIP, STEP = 32, 28, 32               -- tinggi judul kolom, tinggi modul, jarak antar modul
local NAME = {}
for _, m in ipairs(B.MODULES) do NAME[m[1]] = m[2] end

-- Latar preview: salinan kecil wallpaper, dibuat sekali. Aslinya tidak dibuka di sini, karena PNG 4K butuh 33 MB.
local shot, asked = y.state { src = false }, false
local function backdrop()
  if not T.wallpaper then return end
  local dir = HOME .. "/.cache/yazna/preview/"
  local dst = dir .. T.wallpaper:gsub("/", "_") .. ".jpg"
  local f = io.open(dst)
  if f then f:close(); shot.src = dst end
  y.spawn(("[ %s -nt %s ] || { mkdir -p %s; command -v magick >/dev/null && M=magick || M=convert; nice $M %s'[0]' -resize 1200x -quality 88 %s && mv %s %s; }")
    :format(U.q(dst), U.q(T.wallpaper), U.q(dir), U.q(T.wallpaper), U.q(dst .. ".tmp.jpg"), U.q(dst .. ".tmp.jpg"), U.q(dst)),
    function(_, code) if code == 0 then shot.src = dst end end)
end
-- bar yang sesungguhnya, dikecilkan. Lapisan di atasnya menahan klik supaya tombolnya tidak ikut terbuka.
local function preview()
  local mw = y.monitors()[1].width
  local k, h = WIDTH / mw, B.height()
  local H = math.floor(math.min(130, 78 * WIDTH / 640))
  local bar = require("bar").preview(mw)
  bar:set("scale", k)
  return y.stack { width = WIDTH, height = H, radius = U.CARD, clip = true, bg = U.tile,
    y.image { src = function() return shot.src or nil end, visible = function() return shot.src ~= false end, width = WIDTH, height = WIDTH * 9 / 16, fit = "cover", x = 0, y = B.top() and 0 or H - WIDTH * 9 / 16 },
    y.box { x = (WIDTH - mw) / 2, y = B.top() and (h * k - h) / 2 or H - (h * k + h) / 2, width = mw, height = h, bar },
    y.box { place = "fill", on_click = function() end, on_scroll = function() end, on_enter = function() end } }
end
-- gambar kecil tiap gaya: hanya bentuknya
local function sketch(id, on)
  local W, H = COL - 20, 44
  local bar, dot = on and U.on_active or T.on_surface, on and U.active or T.primary
  local function at(x, w, h, up, radius, color) return y.box { x = x, y = B.top() and up or H - h - up, width = w, height = h, radius = radius, bg = color or bar } end
  local r = { width = W, height = H, radius = U.ROW, clip = true, bg = on and y.alpha(U.on_active, 0.16) or U.tile_hover }
  if id == "islands" then r[1], r[2], r[3] = at(7, W * 0.27, 9, 7, 4.5), at(W / 2 - W * 0.1, W * 0.2, 9, 7, 4.5), at(W * 0.73 - 7, W * 0.27, 9, 7, 4.5)
  elseif id == "full" then r[1] = at(0, W, 10, 0, 0)
  elseif id == "floating" then r[1] = at(7, W - 14, 10, 7, 5)
  else r[1], r[2], r[3], r[4] = at(7, W - 14, 10, 7, 3), at(12, W * 0.2, 4, 10, 2, dot), at(W - 12 - W * 0.12, W * 0.12, 4, 10, 2, dot), at(W - 16 - W * 0.24, W * 0.1, 4, 10, 2, dot) end
  return y.stack(r)
end
local function styles()
  local g = { gap = GAP }
  for i, st in ipairs(B.STYLES) do
    local on = B.style().id == st.id
    g[i] = y.column { width = COL, padding = 10, gap = 9, radius = U.CARD, transition = 120, bg = on and U.active or U.tile, hover = { bg = on and U.active or U.tile_hover },
      on_click = function() B.set_style(st.id) end,
      sketch(st.id, on), y.row { justify = "center", U.text(st.name, 12, { weight = "bold", fg = on and U.on_active or T.on_surface }) } }
  end
  return y.row(g)
end

-- susunan modul: seret, atau klik lalu pakai tombol panah
local pickd = y.state { id = false }              -- modul yang dipilih
local drag = y.state { id = false, x = 0, y = 0, col = 0, at = 0 }
local function shift(dz, di)
  local id = pickd.id
  local zone, i = B.zone_of(id or "")
  if not zone then return end
  local z
  for k, v in ipairs(B.ZONES) do if v[1] == zone then z = k end end
  if dz ~= 0 then if B.ZONES[z + dz] then B.put(id, B.ZONES[z + dz][1]) end
  elseif i + di >= 1 and i + di <= #B.layout()[zone] then B.put(id, zone, di > 0 and i + 2 or i - 1) end
end
local function arrow(icon, tip, dz, di)
  return y.row { width = 32, height = 32, radius = 16, justify = "center", tooltip = tip, bg = U.tile, hover = { bg = U.tile_hover }, transition = 120,
    opacity = function() return pickd.id and 1 or 0.4 end, on_click = function() shift(dz, di) end, U.icon(icon, 16) }
end
local function chip(id, col, i)
  local x0, y0 = (col - 1) * (COL + GAP) + 8, HEAD + (i - 1) * STEP
  local from
  local on = function() return pickd.id == id end
  return y.row { x = 8, y = y0, width = COL - 16, height = CHIP, radius = 14, padding = { 0, 12 }, transition = 120, cursor = "hand",
    opacity = function() return drag.id == id and 0.35 or 1 end,
    bg = function() return on() and U.active or U.tile_hover end, hover = { bg = function() return on() and U.active or y.alpha(T.primary, 0.22) end },
    on_drag = function(e)
      from = from or { e.x, e.y }
      if not drag.id and math.abs(e.x - from[1]) + math.abs(e.y - from[2]) < 6 then return end
      local px, py = x0 + e.x, y0 + e.y
      drag.x, drag.y = px - from[1], py - from[2]
      local c = math.max(1, math.min(4, math.floor((px + GAP / 2) / (COL + GAP)) + 1))
      drag.col = c
      drag.at = math.max(1, math.min(#y.untracked(B.layout)[B.ZONES[c][1]] + 1, math.floor((py - HEAD) / STEP + 0.5) + 1))
      drag.id = id
    end,
    on_release = function()
      from = nil
      if drag.id then
        local c, at = drag.col, drag.at
        drag.id = false
        pickd.id = id
        B.put(id, B.ZONES[c][1], at)
      else pickd.id = pickd.id ~= id and id end
    end,
    U.text(NAME[id], 11, { fg = function() return on() and U.on_active or T.on_surface end }) }
end
local function board()
  local l, most = B.layout(), 6
  for _, v in pairs(l) do most = math.max(most, #v) end
  local H = HEAD + most * STEP + 6
  local r = { width = WIDTH, height = H }
  for c, z in ipairs(B.ZONES) do
    local col = { x = (c - 1) * (COL + GAP), y = 0, width = COL, height = H, radius = U.CARD, border_width = 1.5, transition = 100, bg = z[1] ~= "hidden" and U.tile or nil,
      border = function() return drag.id and drag.col == c and T.primary or z[1] == "hidden" and U.edge or U.clear end,
      U.note(z[2], 11, { x = 14, y = 10, weight = "bold" }) }
    for i, id in ipairs(l[z[1]]) do col[#col + 1] = chip(id, c, i) end
    r[c] = y.stack(col)
  end
  -- garis tempat modul akan masuk, dan modul yang sedang diseret
  r[#r + 1] = y.box { width = COL - 16, height = 2, radius = 1, bg = T.primary, visible = function() return drag.id ~= false end,
    x = function() return (math.max(1, drag.col) - 1) * (COL + GAP) + 8 end, y = function() return HEAD + (math.max(1, drag.at) - 1) * STEP - 3 end }
  r[#r + 1] = y.row { width = COL - 16, height = CHIP, radius = 14, padding = { 0, 12 }, bg = U.active, visible = function() return drag.id ~= false end,
    x = function() return drag.x end, y = function() return drag.y end, U.text(function() return NAME[drag.id] or "" end, 11, { weight = "bold", fg = U.on_active }) }
  return y.stack(r)
end
-- jam: contohnya memakai fungsi yang sama dengan bar
local function clock()
  local J, classic = require "jam", B.style().id == "classic"
  local function pick(key) return function() return L[key] end, function(v) L[key] = v end end
  local function flip(key) return U.switch(function() return L[key] end, function() L[key] = not L[key] end) end
  return group(
    y.row { gap = 16, label("Clock", "This is how it looks in the bar"), y.row { height = 34, radius = 17, padding = { 0, 16 }, bg = U.tile, children = function() return { J.view(13, 12, classic) } end } },
    row("Time", nil, U.segment({ { false, "24-hour" }, { true, "12-hour" } }, pick "clock_12h")),
    row("Seconds", nil, flip "clock_seconds"),
    y.column { gap = 12, children = function()
      local style = J.date_style(classic)
      local r = { row("Date", nil, U.segment(J.DATES, function() return J.date_style(classic) end, function(v) L.clock_date = v end)) }
      if style == "custom" then
        r[2] = y.row { height = 40, radius = 20, padding = { 0, 16 }, clip = true, bg = U.tile,
          y.input { grow = 1, size = 13, text = y.untracked(function() return L.clock_custom end), placeholder = "%A %d %b", fg = T.on_surface, placeholder_fg = U.muted, on_change = function(t) L.clock_custom = t end } }
        r[3] = U.note("%a Sat   %A Saturday   %d 26   %b Dec   %B December   %m 12   %Y 2026   %V week number", 11)
      end
      return r
    end },
    row("Divider", "Between the time and the date", U.segment({ { "line", "Line" }, { "dot", "Dot" }, { "none", "None" } }, pick "clock_mark")),
    row("Date first", nil, flip "clock_date_first"))
end
function page.Bar()
  if not asked then asked = true; backdrop() end
  WIDTH = keep.width
  COL = (WIDTH - 3 * GAP) / 4
  local count = { gap = 6, U.button("-", function() D.set("MAX_WORKSPACES", math.max(1, D.MAX_WORKSPACES - 1)) end, { width = 34, pad = 0 }),
    y.row { width = 24, justify = "center", U.text(function() return D.MAX_WORKSPACES end, 13, { weight = "bold" }) }, U.button("+", function() D.set("MAX_WORKSPACES", math.min(10, D.MAX_WORKSPACES + 1)) end, { width = 34, pad = 0 }) }
  return y.column { gap = 12, preview(), styles(),
    y.row { gap = 6, height = 40,
      label("Modules", function() return pickd.id and NAME[pickd.id] .. " selected, use the arrows" or "Drag a module, or click it and use the arrows" end),
      arrow("chevron-left", "Move left", -1, 0), arrow("chevron-right", "Move right", 1, 0), arrow("chevron-up", "Move up", 0, -1), arrow("chevron-down", "Move down", 0, 1),
      U.button("Reset", function() pickd.id = false; B.reset() end, { icon = "reset" }) },
    board(),
    group(row("Position", "Panels open next to the bar", U.segment({ { true, "Top" }, { false, "Bottom" } }, B.top, B.set_top)),
      row("Workspace style", "Dots show which ones have windows", U.segment({ { "dots", "Dots" }, { "numbers", "Numbers" } }, B.spaces, B.set_spaces)),
      row("Workspaces", "Always visible in the bar", y.row(count))),
    clock() }
end

---------------------------------------------------------------- Dock
function page.Dock()
  local dock = require "dock"
  local list = { gap = 6, children = function()
    local r, apps = {}, dock.apps()
    for i, a in ipairs(apps) do
      r[i] = y.row { height = 46, radius = U.ROW, padding = { 0, 6, 0, 12 }, gap = 12, bg = U.clear, hover = { bg = U.tile }, U.app_icon(a.icon, 28), U.text(a.name, 12, { grow = 1 }),
        i > 1 and U.icon_button("arrow-up", 14, function() dock.move(a.id, -1) end, "Move earlier") or false, i < #apps and U.icon_button("arrow-down", 14, function() dock.move(a.id, 1) end, "Move later") or false,
        U.icon_button("close", 14, function() dock.toggle(a.id) end, "Remove") }
    end
    if #r == 0 then r[1] = U.empty("dock", "The dock is empty", "Right-click an app in the start menu to add it", 120) end
    return r
  end }
  local function look(key) return function() return L[key] end, function(v) L[key] = v; y.reload() end end
  local limit = y.row { gap = 6, U.button("-", function() D.set("MAX_DOCK_APPS", math.max(1, D.MAX_DOCK_APPS - 1)) end, { width = 34, pad = 0 }),
    y.row { width = 24, justify = "center", U.text(function() return D.MAX_DOCK_APPS end, 13, { weight = "bold" }) }, U.button("+", function() D.set("MAX_DOCK_APPS", math.min(20, D.MAX_DOCK_APPS + 1)) end, { width = 34, pad = 0 }) }
  return y.column { gap = 14,
    group(row("Show dock", "Hides while a window is open, touch the screen edge to bring it back", U.switch(function() return D.DOCK_ENABLED end, function() D.set("DOCK_ENABLED", not D.DOCK_ENABLED) end)),
      row("Style", "Attached to the edge, or floating above it", U.segment({ { "attached", "Attached" }, { "floating", "Floating" } }, look "dock_style")),
      row("Position", nil, U.segment({ { "left", "Left" }, { "bottom", "Bottom" }, { "right", "Right" } }, look "dock_side")),
      row("Size", nil, U.segment({ { 1, "Small" }, { 2, "Medium" }, { 3, "Large" } }, look "dock_size")),
      row("Name of the active app", "Only when the dock is at the bottom", U.switch(function() return L.dock_label end, function() L.dock_label = not L.dock_label end)),
      row("Most apps", nil, limit)),
    group(y.column { gap = 10, label("Apps", "In the order they appear"), y.column(list) }) }
end

---------------------------------------------------------------- Behavior
function page.Behavior()
  local mode = read("mode") or "auto"
  return y.column { gap = 14,
    group(row("Mode", "Auto follows how bright the wallpaper is", U.segment({ { "light", "Light" }, { "dark", "Dark" }, { "auto", "Auto" } }, function() return mode end, function(v) apply { mode = v } end)),
      range("Brightness threshold", "In auto mode, darker images than this get the dark theme", 0, 255, 1, function() return tonumber(read("brightness_threshold")) or 128 end, "%d", nil,
        function(v) apply { brightness_threshold = ("%d"):format(v) } end)),
    group(range("Volume step", "For each press of the volume keys", 1, 10, 1, function() return L.volume_step end, "%d%%", nil, function(v) L.volume_step = v end),
      range("Brightness step", "For each press of the brightness keys", 1, 10, 1, function() return L.brightness_step end, "%d%%", nil, function(v) L.brightness_step = v end),
      range("Night mode warmth", "Lower is warmer", 2500, 5500, 100, function() return L.night end, "%d K", nil, function(v) L.night = v; require("panel.kontrol").night_changed() end)) }
end

---------------------------------------------------------------- Shortcuts, About
function page.Shortcuts()
  return require("panel.pintasan").page(keep.width)
end
local version = y.state { i3 = "…" }
local update = require "panel.pembaruan"
update.recolor = function() apply() end
update.visible = function() return keep.open and keep.tab == "Updates" end
function page.Updates() return update.page(keep.width) end
function page.About()
  if version.i3 == "…" then y.spawn("i3 --version", function(out) version.i3 = out:match("version (%S+)") or "Unknown" end) end
  local function fact(k, v) return y.row { U.note(k, 12, { grow = 1 }), U.text(v, 12, { weight = "bold", max_width = 320 }) } end
  return y.column { gap = 14,
    y.row { height = 120, radius = U.CARD, bg = U.active, padding = { 0, 26 }, gap = 20, U.icon("arch", 52, U.on_active),
      y.column { grow = 1, gap = 4, U.text("i3, colored by your wallpaper", 18, { weight = "bold", fg = U.on_active }), U.text("Bar, dock, and panels made with Yazna", 12, { fg = y.alpha(U.on_active, 0.8) }) } },
    group(fact("Window manager", function() return "i3 " .. version.i3 end), fact("Desktop shell", "Yazna " .. (y.version or "")), fact("Colors", T.engine .. ", " .. (T.dark and "dark" or "light")),
      fact("Wallpaper", (T.wallpaper or "-"):match("[^/]*$"))),
    y.row { gap = 8, U.button("Dotfiles on GitHub", function() y.exec("xdg-open https://github.com/MDiaznf23/simple-autoricing-i3wm-dotfiles") end, { height = 38 }),
      U.button("Yazna on GitHub", function() y.exec("xdg-open https://github.com/MDiaznf23/yazna") end, { height = 38 }) } }
end

---------------------------------------------------------------- jendela
window = y.window { title = "Settings", class = "yazna-settings", width = 900, height = 620, open = false,
  on_close = function() keep.open, keep.width = false, 640 end,
  on_key = function(e) if e.key == "Escape" then window:close(); return true end end,
  build = function()
    keep.open = true
    local measured
    local side = { width = 212, padding = { 20, 14 }, gap = 4, bg = y.alpha(T.on_surface, 0.035), y.row { height = 44, padding = { 0, 12, 10, 12 }, U.text("Settings", 19, { weight = "bold" }) } }
    for _, t in ipairs(TABS) do
      local on = function() return keep.tab == t[1] end
      side[#side + 1] = y.row { height = 44, radius = 22, padding = { 0, 16 }, gap = 13, transition = 140, on_click = function() keep.tab = t[1] end,
        bg = function() return on() and U.active or U.clear end, hover = { bg = function() return on() and U.active or U.tile_hover end },
        U.icon(t[2], 18, function() return on() and U.on_active or U.muted end), U.text(t[1], 13, { weight = function() return on() and "bold" or "medium" end, fg = function() return on() and U.on_active or T.on_surface end }) }
    end
    return y.stack { U.sheet(0), y.row { align = "stretch", y.column(side),
      y.column { grow = 1, padding = { 1, 12, 20, 24 }, gap = 18,
        -- pengukur: isi dibuat ulang selebar jendelanya saat jendela dibesarkan atau dikecilkan
        y.canvas { height = 1, draw = function(_, w)
          w = math.floor(w) - 12
          if w > 0 and w ~= measured then measured = w; y.after(0.03, function() if measured == w then keep.width = w end end) end
        end },
        y.row { height = 44, padding = { 0, 12, 0, 0 }, y.column { grow = 1, gap = 2, U.text(function() return keep.tab end, 19, { weight = "bold" }), U.note(function() return NOTE[keep.tab] or "" end, 11) },
          y.row { height = 28, radius = 14, padding = { 0, 14 }, bg = U.soft, visible = function() return keep.busy end, U.text("Applying…", 11, { weight = "bold" }) } },
        y.scroll { grow = 1, padding = { 0, 12, 0, 0 }, children = function() local _ = s.rev; return { page[keep.tab]() } end } } } }
  end }
if keep.open then window:open() end
-- yazna msg settings Updates: langsung ke tab itu
y.on("settings", function(tab)
  if tab and page[tab] then keep.tab = tab; if not window.is_open then window:open() end
  elseif window.is_open then window:close() else window:open() end
end)
return { open = function(tab) if tab then keep.tab = tab end; if not window.is_open then window:open() end end }
