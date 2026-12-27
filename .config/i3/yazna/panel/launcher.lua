-- panel/launcher.lua — pencarian aplikasi (Super+d).   yazna msg launcher
local y = yazna
local T, U = require "tema", require "ui"
local ROWS = 6
local f = y.state { list = {}, sel = 1, top = 1 }
local pop

local function query(q) f.list, f.sel, f.top = y.search(q), 1, 1 end
local function move(d)
  local n = #f.list
  if n == 0 then return end
  f.sel = (f.sel - 1 + d) % n + 1
  if f.sel < f.top then f.top = f.sel elseif f.sel >= f.top + ROWS then f.top = f.sel - ROWS + 1 end
end
local function start(i) local a = f.list[i]; pop:close(); if a then y.launch(a) end end
local MOVE = { Down = 1, Up = -1, Next = ROWS, Prior = -ROWS, Tab = 1, ISO_Left_Tab = -1 }

local function row(i)
  local a, on = f.list[i], function() return f.sel == i end
  return y.row { height = 52, radius = U.CARD, padding = { 0, 16, 0, 12 }, gap = 14, on_click = function() start(i) end, transition = 90,
    bg = function() return on() and U.active or U.clear end, hover = { bg = function() return on() and U.active or U.tile end },
    U.app_icon(a.icon, 32), U.text(a.name, 13, { weight = "bold", fg = function() return on() and U.on_active or T.on_surface end }),
    U.text(a.comment, 11, { grow = 1, fg = function() return on() and y.alpha(U.on_active, 0.75) or U.muted end }) }
end
pop = y.popup { anchor = "center",
  on_key = function(e) local d = MOVE[e.key]; if d then move(d); return true end end,
  build = function()
    query("")
    return U.card { width = 580, padding = 12, gap = 10, on_scroll = function(e) move(-e.dir) end,
      y.row { height = 52, radius = U.CARD, padding = { 0, 18 }, gap = 14, bg = U.tile, U.icon("search", 20, T.primary),
        y.input { grow = 1, placeholder = "Search apps", size = 15, placeholder_fg = U.muted, on_change = query, on_submit = function() start(f.sel) end } },
      y.column { height = ROWS * 54 - 2, gap = 2, children = function()
        local r = {}
        for i = f.top, math.min(#f.list, f.top + ROWS - 1) do r[#r + 1] = row(i) end
        if #r == 0 then r[1] = U.empty("search", "Nothing found", nil, 260) end
        return r
      end } }
  end }
y.on("launcher", function() pop:toggle() end)
return pop
