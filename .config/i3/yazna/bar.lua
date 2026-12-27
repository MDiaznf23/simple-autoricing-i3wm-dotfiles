-- bar.lua — bar. Gaya (Islands, Full, Floating, Classic), letak, dan urutan modulnya diatur dari Settings > Bar; lihat tata.lua.
local y = yazna
local T, U, N, B, D, W, J = require "tema", require "ui", require "jaringan", require "tata", require "dotfiles", require "cuaca", require "jam"
local P = {
  menu = require "panel.menu", dashboard = require "panel.dashboard", notif = require "panel.notifikasi",
  media = require "panel.media", kontrol = require "panel.kontrol",
}
local nt, m = y.notifications, y.media
local classic = B.style().id == "classic"
local side = B.top() and "bottom" or "top"                -- kartu muncul menjauhi bar

---------------------------------------------------------------- kartu saat pointer diam di atasnya
local function tip(build) return y.hover_card { delay = 300, gap = 14, side = side, build = function()
  return U.card { radius = U.CARD, padding = 14, build() }
end } end
local function hover(card, p)
  p.on_enter, p.on_leave = function(e) card:enter(e.node) end, function() card:leave() end
  return p
end
local weather_tip = tip(function()
  -- hari pertama menyentuh tepi kiri dan yang terakhir tepi kanan, sejajar dengan baris di atasnya
  local c, days = W.data, { justify = "between" }
  for i, d in ipairs(c.days) do
    days[i] = y.column { align = "center", gap = 6, U.note(d.name, 11), U.icon(W.icon(d.code), 20), U.text(("%.0f°"):format(d.max), 12, { weight = "bold" }), U.note(("%.0f°"):format(d.min), 11) }
  end
  return y.column { gap = 14, width = 258, padding = { 1, 2 },
    y.row { gap = 11, U.icon(W.now, 32, T.primary), U.text(c.temp and ("%.0f°"):format(c.temp) or "--", 28, { weight = "bold", grow = 1 }),
      y.column { align = "end", gap = 2, U.text(W.ready() and W.desc() or "No data", 12, { weight = "bold" }), U.note(require("pengaturan").kota, 11) } },
    U.line(), y.row(days) }
end)
local function facts(rows)                                 -- { { nama, nilai }, ... }
  local r = { gap = 7, width = 210 }
  for _, x in ipairs(rows) do if x[2] and x[2] ~= "" then r[#r + 1] = y.row { gap = 12, U.note(x[1], 11, { grow = 1 }), U.text(x[2], 11, { weight = "bold", max_width = 140 }) } end end
  return y.column(r)
end
local function rate(v)
  if v >= 1048576 then return ("%.1f MB/s"):format(v / 1048576) elseif v >= 1024 then return ("%.0f KB/s"):format(v / 1024) end
  return ("%d B/s"):format(v)
end
local wifi_tip = tip(function()
  local w, sec = N.wifi, false
  for _, n in ipairs(w.list) do if n.connected then sec = n.secured end end
  local r = { { "Network", w.ssid or w.wired and "Wired" or w.powered and "Not connected" or "Wi-Fi is off" } }
  if w.ssid then r[2], r[3] = { "Signal", w.signal .. "%" }, { "Security", sec and "On" or "None" } end
  r[#r + 1], r[#r + 2] = { "Download", rate(y.sys.net_down) }, { "Upload", rate(y.sys.net_up) }
  return facts(r)
end)
local battery_tip = tip(function()
  local model, status = "Unknown", ""
  for _, d in ipairs(y.files("/sys/class/power_supply") or {}) do
    if d:match("^BAT") then
      local function get(k) return ((y.read("/sys/class/power_supply/" .. d .. "/" .. k) or ""):gsub("%s+$", "")) end
      local s = (get "manufacturer" .. " " .. get "model_name"):gsub("^%s+", "")
      model, status = s ~= "" and s or "Unknown", get "status"
      break
    end
  end
  return facts { { "Battery", (y.sys.battery or 0) .. "%" }, { "Status", status }, { "Model", model } }
end)

---------------------------------------------------------------- wadah satu modul
-- Classic: kapsul berwarna. Gaya lain: polos, wadahnya sudah ada.
local pill, pill_hover = T.pick(T.on_primary, T.secondary_fixed_dim), T.pick(T.on_secondary, T.outline)
local H = classic and 19 or 26
local function module(p, ...)
  p.height, p.radius, p.gap, p.transition = H, H / 2, p.gap or 6, 120
  p.padding = p.padding or { 0, classic and 9 or 8 }
  p.bg, p.hover = classic and pill or U.clear, { bg = classic and pill_hover or U.tile_hover }
  for _, n in ipairs { ... } do p[#p + 1] = n end
  return y.row(p)
end
local ICON, TEXT = classic and 13 or 16, classic and 10 or 12
local function icon(name, fg) return U.icon(name, ICON, fg) end
local function text(s, p) p = p or {}; p.weight = p.weight or "medium"; return U.text(s, TEXT, p) end
local function level(v) return v <= 0.33 and "low" or v <= 0.66 and "medium" or "high" end

---------------------------------------------------------------- workspace
-- 1 sampai MAX_WORKSPACES selalu tampil, ditambah yang di atasnya bila sedang dipakai
local function go(n) y.i3.cmd("workspace number " .. n) end
local function workspaces()
  local have, r = {}, {}
  for _, w in ipairs(y.i3.workspaces) do have[w.num] = w end
  local function add(n) local w = have[n]; r[#r + 1] = { num = n, on = w and w.focused or false, urgent = w and w.urgent or false, used = w ~= nil } end
  for i = 1, D.MAX_WORKSPACES do add(i) end
  for _, w in ipairs(y.i3.workspaces) do if w.num > D.MAX_WORKSPACES then add(w.num) end end
  return r
end
local function cycle(dir)
  local now, max = 1, D.MAX_WORKSPACES
  for _, w in ipairs(y.i3.workspaces) do if w.focused then now = w.num end end
  go(dir > 0 and (now >= max and 1 or now + 1) or ((now > max or now <= 1) and max or now - 1))
end
y.on("workspace", function(a)
  if a ~= "next" and a ~= "prev" then return "error: use next or prev" end
  cycle(a == "next" and 1 or -1)
end)
-- yang aktif melebar; penuh = ada window, garis = kosong
local function dot(d)
  return y.stack { height = 20, radius = 10, transition = 170, width = function() return d.on and 34 or 20 end, on_click = function() go(d.num) end,
    bg = function() return d.urgent and T.error_container or d.on and U.active or U.clear end, hover = { bg = function() return d.on and U.active or U.tile_hover end },
    U.text(function() return d.num end, 11, { place = "center", weight = "bold", fg = U.on_active, visible = function() return d.on end }),
    y.box { place = "center", width = 7, height = 7, radius = 3.5, border_width = 1.5, visible = function() return not d.on end,
      border = function() return d.used and T.on_surface or T.outline end, bg = function() return d.used and T.on_surface or U.clear end } }
end
local function number(d)
  return y.row { width = classic and 26 or 28, height = classic and 19 or 24, radius = 12, justify = "center", transition = 150, on_click = function() go(d.num) end,
    bg = function() return d.urgent and T.error_container or d.on and U.active or U.clear end, hover = { bg = function() return d.on and U.active or U.tile_hover end },
    U.text(function() return d.num end, classic and 11 or 12, { weight = function() return d.on and "bold" or "normal" end,
      fg = function() return d.on and U.on_active or d.used and T.on_surface or U.muted end }) }
end

---------------------------------------------------------------- modul
-- live = false untuk bar kecil di pratinjau Settings (tray hanya boleh ada satu)
local mod = {}
function mod.menu()
  return y.row { width = classic and 26 or 28, height = H, radius = H / 2, justify = "center", bg = U.clear, hover = { bg = U.tile_hover }, transition = 120,
    on_click = function() P.menu:toggle() end, U.icon("arch", classic and 17 or 18, classic and T.on_surface or T.primary) }
end
function mod.workspaces()
  return y.row { gap = 6,
    y.row { height = classic and 19 or 24, radius = 12, gap = 2, bg = classic and T.pick(T.surface_container_high, T.secondary_fixed_dim) or U.clear, on_scroll = function(e) cycle(-e.dir) end,
      each = { key = "num", items = workspaces, build = B.spaces() == "dots" and dot or number } },
    y.row { height = classic and 19 or 22, radius = 11, padding = { 0, 10 }, bg = T.tertiary, visible = function() return y.i3.mode ~= "default" end,
      U.text(function() return y.i3.mode end, 11, { weight = "bold", fg = T.on_tertiary, max_width = 160 }) } }
end
function mod.title()
  local has = function() return (y.wm.title or "") ~= "" end
  return module({ gap = 7, on_click = function() P.dashboard:toggle() end, tooltip = function() return has() and #y.wm.title > 32 and y.wm.title or "" end },
    y.stack { width = ICON, height = ICON, y.row { visible = function() return not has() end, icon("monitor", U.muted) },
      y.row { visible = function() return has() and y.wm.class ~= "yazna-settings" end, y.icon(function() return y.window_icon(y.wm.class or "") end, ICON) },
      y.row { visible = function() return has() and y.wm.class == "yazna-settings" end, icon("gear", T.primary) } },
    text(function() return has() and y.wm.title or "Desktop" end, { max_width = 220, fg = function() return has() and T.on_surface or U.muted end }))
end
function mod.clock()
  if classic then return y.row { height = H, padding = { 0, 6 }, gap = 5, on_click = function() P.dashboard:toggle() end, icon("clock", T.primary), J.view(11, 10, true) } end
  return module({ padding = { 0, 10 }, on_click = function() P.dashboard:toggle() end }, J.view(13, 12))
end
function mod.weather()
  return module(hover(weather_tip, { visible = W.ready, on_click = function() P.dashboard:toggle() end }), icon(W.now, classic and T.on_surface or T.primary),
    text(function() return classic and W.desc() or ("%.0f°"):format(W.data.temp or 0) end))
end
function mod.tray(live)
  if not live then return nil end
  return y.row { padding = { 0, 6 }, visible = function() return y.wm.tray > 0 end, y.tray { size = classic and 14 or 16, gap = 9 } }
end
function mod.media()
  return module({ on_click = function(e) if e.button == 2 then m.toggle() else P.media:toggle() end end },
    icon(function() return m.playing and "music-playing" or "music" end, function() return m.playing and not classic and T.primary or T.on_surface end),
    not classic and text(function() return m.title or "" end, { max_width = 130, visible = function() return m.playing and (m.title or "") ~= "" end }) or false)
end
function mod.network()
  local function short(v) return v >= 1048576 and ("%.1fM"):format(v / 1048576) or v >= 1024 and ("%.0fK"):format(v / 1024) or ("%dB"):format(v) end
  return module(hover(wifi_tip, { on_click = function() P.kontrol.wifi:toggle() end }), icon(N.wifi_icon),
    classic and text(function() return "↓" .. short(y.sys.net_down) .. " ↑" .. short(y.sys.net_up) end) or false)
end
function mod.battery()
  local function name()
    local b = y.sys.battery or 0
    if y.sys.charging then return "battery-charging" end
    return b <= 10 and "battery-alert" or b >= 95 and "battery-full" or "battery-" .. math.floor(b / 100 * 7)
  end
  local low = function() return (y.sys.battery or 100) <= 15 and not y.sys.charging end
  return module(hover(battery_tip, { gap = 4, visible = function() return y.sys.battery ~= nil end }), icon(name, function() return low() and T.error or T.on_surface end),
    text(function() return (y.sys.battery or 0) .. "%" end))
end
function mod.notifications()
  local count = function() return #nt.history + #nt.popups end
  return module({ gap = 5, on_click = function(e) if e.button == 3 then nt.dnd = not nt.dnd else P.notif:toggle() end end },
    icon(function() return nt.dnd and "bell-off" or count() > 0 and "bell" or "bell-empty" end),
    not classic and text(function() return count() > 9 and "9+" or count() end, { visible = function() return count() > 0 and not nt.dnd end }) or false)
end
function mod.controls()
  return module({ gap = classic and 8 or 9, on_click = function() P.kontrol:toggle() end, on_scroll = function(e) y.audio:change(e.dir * 0.02) end },
    y.backlight.level and icon(function() return "brightness-" .. level(y.backlight.level or 1) end) or false,
    icon(function() return y.audio.muted and "volume-off" or "volume-" .. level(y.audio.volume) end),
    icon("tune"))
end

---------------------------------------------------------------- wadah
local stops = T.dark
  and { T.on_secondary_fixed, T.surface_dim, T.on_primary_fixed, T.surface_container, T.on_primary, T.surface_container_low, T.on_secondary }
  or { T.secondary_fixed, T.surface_dim, T.primary_fixed_dim, T.surface_container, T.primary_fixed, T.surface_container, T.secondary_fixed_dim }
local tint = y.mix(U.base, U.glow, U.power)                      -- pekat di ujung bar, tenang di tengah

-- isi satu zona, dibuat ulang saat susunannya diubah
local function zone(name, live)
  return y.row { gap = classic and 5 or 3, children = function()
    local r = {}
    for _, id in ipairs(B.layout()[name]) do r[#r + 1] = mod[id](live) end
    return r
  end }
end
-- pulau kosong tidak ditampilkan
local function filled(name, live)
  for _, id in ipairs(B.layout()[name]) do
    if id == "tray" then if live and y.wm.tray > 0 then return true end
    elseif id == "battery" then if y.sys.battery then return true end
    elseif id == "weather" then if W.ready() then return true end
    else return true end
  end
  return false
end
local function island(name, live, size)
  local fill = name == "center" and { U.base, U.base } or { tint, U.base, U.base }
  return y.stack { place = name, height = size, radius = size / 2, clip = true, visible = function() return filled(name, live) end,
    U.gradient(name == "right" and 270 or 90, fill, size / 2, U.edge), y.row { height = size, padding = { 0, 5 }, zone(name, live) } }
end

local function view(width, live)
  local st, top = B.style(), B.top()
  local inner = width - (st.margin > 0 and 20 or 0)
  local row = { place = top and "bottom" or "top", width = inner, height = st.size }
  if st.id == "islands" then row[1], row[2], row[3] = island("left", live, st.size), island("center", live, st.size), island("right", live, st.size)
  else
    row[1] = classic and U.gradient(135, stops, 10, T.outline_variant) or st.id == "full" and U.gradient(90, { tint, U.base, U.base, U.base, tint })
      or U.gradient(90, { tint, U.base, U.base, U.base, tint }, st.size / 2, U.edge)
    if st.id == "full" then row[2] = y.box { place = top and "bottom" or "top", width = width, height = 1, bg = U.edge } end
    for _, z in ipairs { "left", "center", "right" } do row[#row + 1] = y.row { place = z, height = st.size, padding = { 0, classic and 5 or 7 }, zone(z, live) } end
  end
  return { width = width, height = B.height(), dir = "stack", y.stack(row) }
end

local p = view(y.monitors()[1].width, true)
p.edge, p.width = B.top() and "top" or "bottom", nil
y.panel(p)

-- bar yang sama, untuk pratinjau di Settings
return { preview = function(width) return y.stack(view(width, false)) end }
