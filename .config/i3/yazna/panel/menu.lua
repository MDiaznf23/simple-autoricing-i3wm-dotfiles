-- panel/menu.lua — start menu: lembar setinggi layar. Favorit di atas, lalu semua aplikasi per kategori dalam satu daftar.
-- Ketik untuk mencari, panah + Enter memilih, klik kanan untuk favorit dan dock. Rel ikon di kiri melompat ke kategorinya.   yazna msg menu
local y = yazna
local T, U, S, B = require "tema", require "ui", require "pengaturan", require "tata"
local WIDTH, RAIL, MAX = 430, 58, 12
-- isi awal Favorites, dicari yang terpasang (nama file .desktop). Selanjutnya cukup klik kanan sebuah aplikasi.
local FIRST = { "firefox", "brave-browser", "google-chrome", "chromium", "zen", "pcmanfm", "org.kde.dolphin", "Alacritty", "code", "nvim",
  "org.telegram.desktop", "telegram", "discord", "spotify", "vlc", "mpv", "gimp", "libreoffice-writer", "thunderbird" }
local RULES = {      -- urutan = prioritas pencocokan dan urutan tampil
  { "Internet", "Network WebBrowser Email InstantMessaging Chat" },
  { "Multimedia", "AudioVideo Audio Video Music Player Recorder" },
  { "Office", "Office WordProcessor Spreadsheet Presentation Calendar ContactManagement" },
  { "Graphics", "Graphics Photography Viewer 2DGraphics 3DGraphics" },
  { "Development", "Development IDE Debugger RevisionControl WebDevelopment" },
  { "Games", "Game Emulator ArcadeGame BoardGame CardGame" },
  { "System", "System TerminalEmulator FileManager Monitor PackageManager" },
  { "Settings", "Settings Preferences DesktopSettings HardwareSettings" },
  { "Education", "Science Education Math Astronomy Chemistry" },
  { "Utilities", "Utility Archiving Accessibility Clock Calculator" },
  { "Other", "" },
}
local function category(app)
  local has = {}
  for c in app.categories:gmatch("[^;]+") do has[c] = true end
  for _, r in ipairs(RULES) do for k in r[2]:gmatch("%S+") do if has[k] then return r[1] end end end
  return "Other"
end

---------------------------------------------------------------- data
local m = y.state { query = false, found = {}, sel = 0, at = "Favorites", rev = 0 }
local saved = y.persist("menu-i3", { pins = false })
local by_id, groups, cats = {}, {}, {}
local order, nodes, heads, menu, body = {}, {}, {}, nil, nil        -- order: aplikasi sesuai urutan tampil, untuk tombol panah

local function gather()
  by_id, groups, cats = {}, {}, {}
  for _, a in ipairs(y.apps()) do
    by_id[a.id] = a
    local c = category(a)
    groups[c] = groups[c] or {}
    table.insert(groups[c], a)
  end
  for _, r in ipairs(RULES) do
    local l = groups[r[1]]
    if l then cats[#cats + 1] = r[1]; table.sort(l, function(a, b) return a.name:lower() < b.name:lower() end) end
  end
  if not saved.pins then
    local r = {}
    for _, id in ipairs(FIRST) do if by_id[id] and #r < 8 then r[#r + 1] = id end end
    saved.pins = r
  end
end
local function favorites()
  local r = {}
  for _, id in ipairs(saved.pins or {}) do if by_id[id] and #r < MAX then r[#r + 1] = by_id[id] end end
  return r
end
local function is_favorite(id) for _, x in ipairs(saved.pins or {}) do if x == id then return true end end return false end
local function toggle_favorite(a)
  local r, had = {}, false
  for _, x in ipairs(saved.pins or {}) do if x == a.id then had = true elseif by_id[x] then r[#r + 1] = x end end
  if not had then r[#r + 1] = a.id end
  saved.pins = r
end
local function launch(a) if a then menu:close(); y.launch(a) end end

local function key(e)
  local d, n = e.key == "Down" and 1 or e.key == "Up" and -1, #order
  if not d or n == 0 then return end
  m.sel = m.sel == 0 and (d > 0 and 1 or n) or math.max(1, math.min(n, m.sel + d))
  if nodes[m.sel] then nodes[m.sel]:reveal() end
  return true
end

---------------------------------------------------------------- potongan
local target
local context = y.menu(function()
  local dock = require "dock"
  local fav = is_favorite(target.id)
  return { { "Open", function() launch(target) end }, "-",
    { fav and "Remove from favorites" or "Add to favorites", function() toggle_favorite(target) end, disabled = not fav and #favorites() >= MAX },
    { dock.has(target.id) and "Remove from dock" or "Add to dock", function() dock.toggle(target.id) end } }
end, { style = U.menu_style })
local function pressed(a) return function(e) if e.button == 3 then target = a; context:open(e.node) else launch(a) end end end

local function add(a) order[#order + 1] = a; return #order end
local function tile(a)
  local i = add(a)
  local on = function() return m.sel == i end
  return y.column { height = 84, radius = U.CARD, justify = "center", align = "center", gap = 7, transition = 110, on_click = pressed(a), ref = function(n) nodes[i] = n end,
    bg = function() return on() and U.soft or U.tile end, hover = { bg = U.tile_hover }, U.app_icon(a.icon, 34), U.text(a.name, 10, { max_width = 68 }) }
end
local function row(a)
  local i = add(a)
  local on = function() return m.sel == i end
  local fg = function() return on() and U.on_active or T.on_surface end
  return y.row { height = 44, radius = U.ROW, padding = { 0, 12, 0, 10 }, gap = 12, transition = 110, on_click = pressed(a), ref = function(n) nodes[i] = n end,
    bg = function() return on() and U.active or U.clear end, hover = { bg = function() return on() and U.active or U.tile end },
    U.app_icon(a.icon, 28), U.text(a.name, 12, { grow = 1, fg = fg }), is_favorite(a.id) and U.icon("star", 13, function() return on() and U.on_active or T.outline end) or false }
end
local function heading(name)
  local n = y.row { height = 34, padding = { 6, 10, 0, 10 }, U.note(name, 11, { weight = "bold" }) }
  heads[name] = n
  return n
end
local function jump(name)
  m.at, m.sel = name, 0
  local _, top = body:rect()
  local _, now = heads[name]:rect()
  if top and now then body:scroll(now - top) end
end
local function content()
  order, nodes, heads = {}, {}, {}
  local r = {}
  if m.query then
    for i, a in ipairs(m.found) do r[i] = row(a) end
    if #r == 0 then r[1] = U.empty("search", "Nothing found", nil, 260) end
    return r
  end
  local fav = { columns = 4, gap = 8 }
  for i, a in ipairs(favorites()) do fav[i] = tile(a) end
  r[1] = heading "Favorites"
  r[2] = #fav > 0 and y.grid(fav) or y.row { height = 60, radius = U.CARD, justify = "center", bg = U.tile, U.note("Right-click an app to add it here", 11) }
  for _, c in ipairs(cats) do
    r[#r + 1] = heading(c)
    for _, a in ipairs(groups[c]) do r[#r + 1] = row(a) end
  end
  return r
end
local function rail_item(name)
  local on = function() return m.at == name and not m.query end
  return y.row { width = 40, height = 34, radius = 17, justify = "center", transition = 140, tooltip = name, on_click = function() if not m.query then jump(name) end end,
    bg = function() return on() and U.active or U.clear end, hover = { bg = function() return on() and U.active or U.tile_hover end },
    U.icon("cat-" .. name:lower(), 18, function() return on() and U.on_active or U.muted end) }
end
local function greeting()
  local h = tonumber(os.date("%H"))
  return (h < 5 and "Good night" or h < 12 and "Good morning" or h < 18 and "Good afternoon" or "Good evening") .. ", " .. U.user()
end

---------------------------------------------------------------- lembar
menu = U.corner("menu", { on_key = key, build = function()
  gather()
  m.query, m.sel, m.at = false, 0, "Favorites"
  local HEIGHT = math.min(760, y.monitors()[1].height - B.gap() - 10)
  local rail = { width = RAIL, padding = { 14, 0 }, gap = 3, align = "center", bg = y.alpha(T.on_surface, 0.035), rail_item "Favorites" }
  for _, c in ipairs(cats) do rail[#rail + 1] = rail_item(c) end
  local search = y.input { grow = 1, placeholder = "Search apps", size = 13, placeholder_fg = U.muted,
    on_change = function(q) if q:match("^%s*$") then m.query, m.sel = false, 0 else m.found = y.search(q); m.query, m.sel = q, 1 end end,
    on_submit = function() launch(order[m.sel]) end }
  local function leave(fn) return function() menu:close(); fn() end end
  return U.card { width = WIDTH, height = HEIGHT, dir = "row", align = "stretch",
    y.column(rail),
    y.column { grow = 1, padding = { 16, 6, 16, 16 }, gap = 14,
      y.row { height = 44, padding = { 0, 10, 0, 0 }, gap = 12, y.image { src = S.foto, width = 44, height = 44, fit = "cover", radius = 22 },
        y.column { grow = 1, gap = 2, U.text(greeting(), 14, { weight = "bold" }), U.note(os.date("%A, %d %B"), 11) },
        U.round("gear", leave(function() require("panel.setelan").open() end), "Settings", nil, 34), U.round("power", leave(function() require("panel.daya"):open() end), "Power", nil, 34) },
      y.row { padding = { 0, 10, 0, 0 }, y.row { grow = 1, height = 44, radius = 22, padding = { 0, 16 }, gap = 12, bg = U.tile, U.icon("search", 17, T.primary), search } },
      y.scroll { height = HEIGHT - 32 - 44 - 44 - 28, gap = 2, padding = { 0, 10, 0, 0 }, ref = function(n) body = n end, children = content } } }
end })
y.on("menu", function() menu:toggle() end)
return menu
