-- tata.lua — gaya bar dan susunan modulnya. Diatur dari jendela Settings, tab Bar.
-- Pilihanmu tersimpan di ~/.local/state/yazna/bar-i3.json, jadi file ini tidak perlu diubah.
local y = yazna
local M = {}

M.MODULES = { { "menu", "Menu" }, { "workspaces", "Workspaces" }, { "title", "Window title" }, { "clock", "Clock" }, { "weather", "Weather" }, { "tray", "Tray" },
  { "media", "Media" }, { "network", "Network" }, { "battery", "Battery" }, { "notifications", "Notifications" }, { "controls", "Controls" } }
M.ZONES = { { "left", "Left" }, { "center", "Center" }, { "right", "Right" }, { "hidden", "Hidden" } }
-- size = tinggi bar, margin = jarak dari tepi layar
local RIGHT = { "tray", "media", "network", "battery", "notifications", "controls" }
M.STYLES = {
  { id = "islands", name = "Islands", size = 34, margin = 8, spaces = "dots",
    left = { "menu", "workspaces", "title" }, center = { "clock", "weather" }, right = RIGHT },
  { id = "full", name = "Full", size = 36, margin = 0, spaces = "dots",
    left = { "menu", "workspaces", "title" }, center = { "clock", "weather" }, right = RIGHT },
  { id = "floating", name = "Floating", size = 36, margin = 8, spaces = "dots",
    left = { "menu", "workspaces", "title" }, center = { "clock", "weather" }, right = RIGHT },
  { id = "classic", name = "Classic", size = 27, margin = 10, spaces = "numbers",
    left = { "menu", "workspaces", "weather" }, center = { "title" }, right = { "tray", "network", "battery", "notifications", "media", "controls", "clock" } },
}

-- layouts dan spaces disimpan per gaya: mengubah satu gaya tidak menyentuh yang lain
local keep = y.persist("bar-i3", { style = "islands", top = true, layouts = {}, spaces = {} })

function M.style()
  for _, s in ipairs(M.STYLES) do if s.id == keep.style then return s end end
  return M.STYLES[1]
end
function M.top() return keep.top ~= false end
function M.spaces() return keep.spaces[M.style().id] or M.style().spaces end
function M.height() local s = M.style(); return s.size + s.margin end           -- ruang yang dipakai bar di layar
function M.gap() return M.height() + 10 end                                     -- jarak panel dari tepi layar

-- susunan gaya sekarang: { left = {...}, center = {...}, right = {...}, hidden = {...} }
-- Tiap modul dijamin muncul tepat sekali, walau file simpanannya rusak atau berasal dari versi lama.
function M.layout()
  local s = M.style()
  local saved, r, known, seen = keep.layouts[s.id], {}, {}, {}
  for _, m in ipairs(M.MODULES) do known[m[1]] = true end
  for _, z in ipairs(M.ZONES) do
    r[z[1]] = {}
    for _, id in ipairs(type(saved) == "table" and type(saved[z[1]]) == "table" and saved[z[1]] or not saved and s[z[1]] or {}) do
      if known[id] and not seen[id] then seen[id] = true; table.insert(r[z[1]], id) end
    end
  end
  for _, m in ipairs(M.MODULES) do if not seen[m[1]] then table.insert(r.hidden, m[1]) end end
  return r
end
function M.zone_of(id)
  local l = M.layout()
  for _, z in ipairs(M.ZONES) do for i, m in ipairs(l[z[1]]) do if m == id then return z[1], i end end end
end

local function with(t, k, v)
  local r = {}
  for a, b in pairs(t) do r[a] = b end
  r[k] = v
  return r
end
-- pindahkan modul ke sebuah zona. at = urutannya sebelum modul itu diangkat (kosong = paling akhir)
function M.put(id, zone, at)
  local l = M.layout()
  local from, i = M.zone_of(id)
  if not from or not l[zone] then return end
  table.remove(l[from], i)
  if at and from == zone and i < at then at = at - 1 end
  table.insert(l[zone], math.max(1, math.min(at or #l[zone] + 1, #l[zone] + 1)), id)
  keep.layouts = with(keep.layouts, M.style().id, l)
end
function M.reset()
  local id = M.style().id
  keep.layouts, keep.spaces = with(keep.layouts, id, nil), with(keep.spaces, id, nil)
end
function M.set_spaces(v) keep.spaces = with(keep.spaces, M.style().id, v) end
-- tinggi dan letak bar milik window-nya, jadi dua ini perlu muat ulang
function M.set_style(id) if id ~= keep.style then keep.style = id; y.reload() end end
function M.set_top(on) if on ~= M.top() then keep.top = on; y.reload() end end

-- Letak panel: di sisi yang sama dengan modulnya. Start menu selalu di kiri, kecuali modulnya di kanan.
function M.place(id)
  local zone, gap = M.zone_of(id), M.gap()
  local side = zone == "center" and id ~= "menu" and "" or (zone == "left" or id == "menu" and zone ~= "right") and "-left" or "-right"
  return (M.top() and "top" or "bottom") .. side, { M.top() and gap or 10, 10, M.top() and 10 or gap, 10 }
end
-- popup yang letaknya dihitung setiap kali dibuka
function M.popup(id, p)
  p.anchor, p.margin = nil, nil
  return y.popup(setmetatable(p, { __index = function(_, k)
    if k ~= "anchor" and k ~= "margin" then return nil end
    local a = y.untracked(function() return { M.place(id) } end)
    return k == "anchor" and a[1] or a[2]
  end }))
end

return M
