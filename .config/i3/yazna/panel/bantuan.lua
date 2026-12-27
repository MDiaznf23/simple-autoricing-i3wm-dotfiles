-- panel/bantuan.lua — daftar pintasan keyboard yang bisa dicari (Super+Shift+h). Klik salah satu untuk mengubahnya.   yazna msg help
local y = yazna
local T, U, K = require "tema", require "ui", require "pintasan"
local M = {}

local function cap(k) return y.row { height = 24, min_width = 28, radius = 8, padding = { 0, 8 }, justify = "center", bg = U.tile_hover, U.text(k, 11, { weight = "bold" }) } end
function M.row(b)
  local keys = { gap = 4 }
  for i, k in ipairs(b.keys) do keys[i] = cap(k) end
  return y.row { height = 36, radius = 10, padding = { 0, 6, 0, 12 }, gap = 12, bg = U.clear, hover = { bg = U.tile }, transition = 120,
    on_click = not b.fixed and function() require("panel.pintasan").edit(b) end or nil, U.text(b.name, 12, { grow = 1 }), y.row(keys) }
end
-- semua kelompok dalam `columns` kolom; q = kata yang dicari
function M.groups(q, columns)
  local by, cols, tall = {}, {}, {}
  q = (q or ""):lower()
  for _, b in ipairs(K.list()) do
    if (b.name .. " " .. table.concat(b.keys, "+")):lower():find(q, 1, true) then by[b.group] = by[b.group] or {}; table.insert(by[b.group], b) end
  end
  for i = 1, columns do cols[i], tall[i] = { grow = 1, gap = 12 }, 0 end
  local any = false
  for _, g in ipairs(K.GROUPS) do
    if by[g] then
      any = true
      local at = 1
      for i = 2, columns do if tall[i] < tall[at] then at = i end end
      local r = { radius = U.CARD, bg = U.plate, padding = { 10, 8 }, y.row { height = 26, padding = { 0, 12 }, U.note(g, 11, { weight = "bold" }) } }
      for _, b in ipairs(by[g]) do r[#r + 1] = M.row(b) end
      tall[at] = tall[at] + #r + 1
      table.insert(cols[at], y.column(r))
    end
  end
  if not any then return U.empty("search", "Nothing found") end
  local r = { gap = 12, align = "start", uniform = true }
  for i, c in ipairs(cols) do r[i] = y.column(c) end
  return y.row(r)
end

local s = y.state { query = "" }
local pop = y.popup { anchor = "center", build = function()
  s.query = ""
  return U.card { width = 820, padding = 16, gap = 14,
    y.row { height = 48, radius = U.CARD, padding = { 0, 18 }, gap = 14, bg = U.tile, U.icon("keyboard", 20, T.primary),
      y.input { grow = 1, size = 14, placeholder = "Search shortcuts", placeholder_fg = U.muted, on_change = function(q) s.query = q end } },
    y.scroll { height = 500, children = function() local _ = require("panel.pintasan").changed(); return { M.groups(s.query, 2) } end } }
end }
y.on("help", function() pop:toggle() end)
return M
