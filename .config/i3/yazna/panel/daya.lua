-- panel/daya.lua — keluar, kunci, matikan. Yang berbahaya harus ditekan dua kali.   yazna msg power
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local s = y.state { sel = 1, armed = 0 }
local pop
local ITEMS = {
  { "Lock", "lock", function() U.lock() end },
  { "Suspend", "suspend", function() U.lock("systemctl suspend") end },
  { "Log out", "logout", function() y.exec("i3-msg exit") end, true },
  { "Hibernate", "hibernate", function() U.lock("systemctl hibernate") end, true },
  { "Restart", "reboot", function() y.exec("systemctl reboot") end, true },
  { "Shut down", "power", function() y.exec("systemctl poweroff") end, true },
}
local function press(i)
  s.sel = i
  if ITEMS[i][4] and s.armed ~= i then s.armed = i; return end
  pop:close()
  ITEMS[i][3]()
end
local function uptime()
  local t = tonumber((y.read("/proc/uptime") or "0"):match("^%d+"))
  return ("Up for %d h %02d min"):format(t / 3600, t / 60 % 60)
end

pop = y.popup { anchor = "center",
  on_key = function(e)
    local d = (e.key == "Right" or e.key == "Tab") and 1 or (e.key == "Left" or e.key == "ISO_Left_Tab") and -1
    if d then s.sel, s.armed = (s.sel - 1 + d) % #ITEMS + 1, 0; return true end
    if e.key == "Return" or e.key == "KP_Enter" then press(s.sel); return true end
  end,
  build = function()
    s.sel, s.armed = 1, 0
    local r = { gap = 8, justify = "between" }
    for i, it in ipairs(ITEMS) do
      local on, armed = function() return s.sel == i end, function() return s.armed == i end
      local fg = function() return armed() and T.on_error_container or on() and U.on_active or T.on_surface end
      r[i] = y.row { height = 60, radius = 30, padding = { 0, 19 }, gap = 11, transition = 150,
        bg = function() return armed() and T.error_container or on() and U.active or U.tile end,
        on_enter = function() if s.sel ~= i then s.sel, s.armed = i, 0 end end, on_click = function() press(i) end,
        U.icon(it[2], 22, fg), U.text(function() return armed() and "Press again" or it[1] end, 13, { weight = "bold", fg = fg, visible = on }) }
    end
    return U.card { width = 560, padding = 18, gap = 18,
      y.row { gap = 12, y.image { src = S.foto, width = 42, height = 42, radius = 21, fit = "cover" },
        y.column { grow = 1, gap = 2, U.text("See you, " .. U.user(), 16, { weight = "bold" }), U.note(uptime(), 11) } },
      y.row(r) }
  end }
y.on("power", function() pop:toggle() end)
return pop
