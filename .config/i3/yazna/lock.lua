-- lock.lua — layar kunci dengan warna wallpaper.   yazna lock -c ~/.config/i3/yazna/lock.lua
-- pratinjau tanpa mengunci: yazna -c ~/.config/i3/yazna/lock.lua
local y = yazna
local T, U = require "tema", require "ui"
local L = y.lock
y.config { font = T.font, fg = T.on_surface }

y.lock_screen { build = function()
  return y.stack { bg = T.surface,
    y.image { src = "screenshot" }, y.box { bg = y.alpha(U.base, T.pick(0.6, 0.66)) },
    y.column { place = "bottom-left", padding = { 0, 0, 84, 84 }, gap = 0,
      U.text(y.clock(require("jam").time(true)), 112, { weight = "bold", fg = T.primary }),
      U.text(y.clock("%A, %d %B"), 20, { padding = { 0, 6 } }),
      y.box { height = 34 },
      y.row { width = 320, height = 54, radius = 27, padding = { 0, 20 }, gap = 14, transition = 160, border_width = 2,
        bg = function() return L.status == "wrong" and T.error_container or y.alpha(U.base, 0.85) end,
        border = function() return L.status == "wrong" and T.error or L.status == "checking" and T.tertiary or L.length > 0 and T.primary or U.edge end,
        U.icon("lock", 20, function() return L.status == "wrong" and T.on_error_container or T.primary end),
        y.row { gap = 7, children = function()
          if L.length == 0 then return { U.text(L.status == "wrong" and "Wrong password" or "Password", 14, { fg = L.status == "wrong" and T.on_error_container or U.muted }) } end
          local r = {}
          for i = 1, math.min(15, L.length) do r[i] = y.box { width = 9, height = 9, radius = 4.5, bg = T.primary } end
          return r
        end } },
      U.note(function()
        return L.caps and "Caps Lock is on" or L.status == "checking" and "Checking…" or L.fails > 0 and L.fails .. " failed" or " "
      end, 12, { padding = { 10, 20 } }) } }
end }
