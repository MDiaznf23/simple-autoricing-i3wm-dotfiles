-- dock.lua — dock, menempel di tepi layar atau melayang (Settings > Dock). Tampil saat workspace kosong; saat ada window, muncul bila pointer menyentuh tepinya.
--   latar tipis = aplikasinya sedang jalan, kapsul berwarna + nama = sedang dipakai
--   klik kiri buka aplikasi atau pindah antar window-nya, klik tengah window baru, klik kanan menu
local y = yazna
local T, U, S, D, B, L = require "tema", require "ui", require "pengaturan", require "dotfiles", require "tata", require "pilihan"
local M = {}

---------------------------------------------------------------- isi
local keep = y.persist("dock-i3", { apps = false })
if not keep.apps then                     -- pertama kali: ambil isi dock Eww yang lama bila masih ada
  local old, r = y.json.decode(y.read(os.getenv("HOME") .. "/.config/eww/apps.json") or ""), {}
  for _, a in ipairs(type(old) == "table" and old or {}) do if type(a) == "table" and a.name then r[#r + 1] = a.name end end
  keep.apps = #r > 0 and r or S.dock
end
function M.has(id) for _, x in ipairs(keep.apps) do if x == id then return true end end return false end
function M.apps()                         -- yang terpasang saja, sebanyak batasnya
  local by, r = {}, {}
  for _, a in ipairs(y.apps()) do by[a.id] = a end
  for _, id in ipairs(keep.apps) do if by[id] and #r < D.MAX_DOCK_APPS then r[#r + 1] = by[id] end end
  return r
end
function M.full() return #M.apps() >= D.MAX_DOCK_APPS end
function M.toggle(id)
  if not M.has(id) and M.full() then U.notify("Dock", "Max " .. D.MAX_DOCK_APPS .. " apps in dock"); return end
  local r, had = {}, false
  for _, x in ipairs(keep.apps) do if x == id then had = true else r[#r + 1] = x end end
  if not had then r[#r + 1] = id end
  keep.apps = r
end
function M.move(id, d)                    -- geser satu tempat di antara aplikasi yang tampil
  local shown, other = M.apps(), nil
  for i, a in ipairs(shown) do if a.id == id then other = shown[i + d] end end
  if not other then return end
  local r = {}
  for i, x in ipairs(keep.apps) do r[i] = x == id and other.id or x == other.id and id or x end
  keep.apps = r
end

---------------------------------------------------------------- kapan tampil
local s = y.state { near = false, menu = false }
local full = y.persist("fullscreen-i3", { ids = {} }, { disk = false })       -- dock tidak muncul di atas window fullscreen
y.i3.on("window", function(e)
  local c = e.container
  if not c or not c.window then return end
  local on = e.change ~= "close" and (c.fullscreen_mode or 0) > 0 or nil
  if full.ids[c.window] == on then return end
  local r = {}
  for k, v in pairs(full.ids) do r[k] = v end
  r[c.window] = on
  full.ids = r
end)
local function state()
  local any, covered = false, false
  for _, w in ipairs(y.wm.windows) do
    if w.desktop == y.wm.current then any = true; covered = covered or full.ids[w.id] == true end
  end
  return any, covered
end
-- pointer ada di garis tepi atau di atas dock. Keduanya dicatat terpisah.
local over, leave = {}, nil
local function near(who, on)
  over[who] = on or nil
  if next(over) then
    if leave then leave(); leave = nil end
    s.near = true
  elseif not leave then leave = y.after(0.5, function() leave = nil; s.near = next(over) ~= nil end) end
end

---------------------------------------------------------------- tampilan
local SIDE = L.dock_side
local flat = SIDE == "bottom"             -- mendatar; kiri dan kanan tegak, tanpa nama
local TILE, ICON = ({ 40, 48, 58 })[L.dock_size] or 48, ({ 26, 32, 40 })[L.dock_size] or 32

local function windows(a)
  local r = {}
  for _, w in ipairs(y.wm.windows) do local x = w.class ~= "" and y.window_app(w.class); if x and x.id == a.id then r[#r + 1] = w end end
  return r
end
local function press(a)                   -- fokus; ditekan lagi = window berikutnya
  local l = windows(a)
  if #l == 0 then return y.launch(a) end
  local i = 0
  for j, w in ipairs(l) do if w.focused then i = j end end
  y.wm.focus(l[i % #l + 1].id)
end
local target
local menu = y.menu(function()
  s.menu = true
  local r = { { "New window", function() y.launch(target) end } }
  local l = windows(target)
  if #l > 0 then r[2] = { #l > 1 and "Close " .. #l .. " windows" or "Close window", function() for _, w in ipairs(l) do y.wm.close(w.id) end end } end
  r[#r + 1] = "-"
  r[#r + 1] = { "Remove from dock", function() M.toggle(target.id) end }
  return r
end, { side = flat and "top" or SIDE == "left" and "right" or "left", style = U.menu_style })
-- selama menu terbuka, dock tidak menerima kabar pointer pergi. Jadi dianggap pergi saat menunya tertutup.
local closed = menu.after_close
menu.after_close = function() closed(); s.menu = false; near("dock", false) end

local function item(a)
  local focused = function() for _, w in ipairs(windows(a)) do if w.focused then return true end end return false end
  local label = function() return flat and L.dock_label and focused() end
  return y.row { height = TILE, radius = U.ROW, padding = { 0, math.floor((TILE - ICON) / 2) }, gap = 9, transition = 150, tooltip = function() return not label() and a.name or "" end,
    bg = function() return focused() and U.active or #windows(a) > 0 and U.tile_hover or U.clear end,
    hover = { bg = function() return focused() and U.active or y.alpha(T.primary, 0.22) end },
    on_click = function(e) if e.button == 3 then target = a; menu:open(e.node) elseif e.button == 2 then y.launch(a) else press(a) end end,
    U.app_icon(a.icon, ICON), U.text(a.name, 12, { weight = "bold", max_width = 130, fg = U.on_active, visible = label }) }
end

local FLOAT = L.dock_style == "floating" and 10 or 0                          -- jarak dari tepi layar
local bar_here = SIDE == "bottom" and not B.top() and B.height() or 0         -- bar di bawah: dock duduk di atasnya
-- gap = jarak dari tepi. Saat ada window, dock yang menempel menyisakan 1 px supaya tidak menutupi garis pemicunya.
local function margin(gap)
  local at = { left = 4, right = 2, bottom = 3 }
  local m = { 0, 0, 0, 0 }
  m[at[SIDE]] = gap + bar_here
  return m
end
local shelf
shelf = { anchor = SIDE, on_close = function() over.dock = nil end, when = function()
    if not D.DOCK_ENABLED or #M.apps() == 0 then return false end
    local any, covered = state()
    shelf.margin = margin(FLOAT > 0 and FLOAT or any and 1 or 0)
    return not any or not covered and (s.near or s.menu)
  end, build = function()
  return y.stack { radius = 0, on_enter = function() near("dock", true) end, on_leave = function() near("dock", false) end,
    U.sheet(U.PANEL + (FLOAT > 0 and 0 or 4), FLOAT == 0 and bar_here == 0 and SIDE or nil),
    y.box { dir = flat and "row" or "column", padding = 7, gap = 4, children = function()
      local r = {}
      for i, a in ipairs(M.apps()) do r[i] = item(a) end
      return r
    end } }
end }
y.overlay(shelf)
-- garis 1 px di tepi layar: pointer di sini memunculkan dock
y.overlay { anchor = SIDE, margin = margin(0), on_close = function() over.edge = nil end, when = function() local any, covered = state(); return D.DOCK_ENABLED and any and not covered end, build = function()
  local mon = y.monitors()[1]
  return y.box { width = flat and mon.width or 1, height = flat and 1 or mon.height - 2 * B.height(), bg = U.clear, on_enter = function() near("edge", true) end, on_leave = function() near("edge", false) end }
end }

return M
