-- osd.lua — volume & kecerahan, lengkap dengan tombol keyboard-nya (tidak perlu bindsym di config i3).
--   yazna msg volume +5 | -5 | mute        yazna msg brightness +5 | -5
local y = yazna
local T, U = require "tema", require "ui"
local L = require "pilihan"
local s = y.state { what = "volume" }
local function vol() return s.what == "volume" end
local function level() if vol() then return y.audio.volume end return y.backlight.level or 0 end

local function icon() return not vol() and "brightness-medium" or y.audio.muted and "volume-off" or "volume-high" end

local osd = y.overlay { open = false, anchor = "right", margin = { 0, 14, 0, 0 }, click_through = true, build = function()
  local quiet = function() return vol() and y.audio.muted end
  return y.stack { width = 54, height = 220, radius = 27, clip = true, U.sheet(27),
    y.canvas { draw = function(c, w, h)
      local v = 54 + (h - 54) * math.min(1, level())
      c:color(quiet() and T.outline or U.active):rrect(0, h - v, w, v, 27):fill()
    end },
    y.row { place = "bottom", width = 54, height = 54, justify = "center", U.icon(icon, 22, U.on_active) },
    y.row { place = "top", height = 40, U.text(function() return math.floor(level() * 100 + 0.5) end, 13, { weight = "bold",
      fg = function() return level() > 0.88 and U.on_active or T.on_surface end }) } }
end }

local function step(what, d)
  s.what = what
  local t = what == "volume" and y.audio or y.backlight
  if d == "mute" then y.audio:toggle_mute() else t:change(d / 100) end
  osd:flash(1.5)
end
local function command(what)
  return function(a)
    local d = tonumber((a or ""):match("^([+-]%d+)%%?$")) or a == "mute" and what == "volume" and "mute"
    if not d then return "error: use +5 or -5" end
    step(what, d)
  end
end
y.on("volume", command "volume")
y.on("brightness", command "brightness")

y.bind("XF86AudioRaiseVolume", function() step("volume", L.volume_step) end)
y.bind("XF86AudioLowerVolume", function() step("volume", -L.volume_step) end)
y.bind("XF86AudioMute", function() step("volume", "mute") end)
y.bind("XF86MonBrightnessUp", function() step("brightness", L.brightness_step) end)
y.bind("XF86MonBrightnessDown", function() step("brightness", -L.brightness_step) end)
y.bind("XF86AudioPlay", function() y.media.toggle() end)
y.bind("XF86AudioPause", function() y.media.toggle() end)
y.bind("XF86AudioStop", function() if y.media.playing then y.media.toggle() end end)
y.bind("XF86AudioNext", function() y.media.next() end)
y.bind("XF86AudioPrev", function() y.media.previous() end)
