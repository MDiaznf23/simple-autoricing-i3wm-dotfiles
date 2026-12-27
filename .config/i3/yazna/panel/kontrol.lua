-- kontrol.lua — control center + panel WiFi, Bluetooth, dan Audio.
-- Ubin: klik ikon bulatnya = nyala/mati, klik sisanya = buka rinciannya.
local y = yazna
local T, U, S, N, L = require "tema", require "ui", require "pengaturan", require "jaringan", require "pilihan"
local w, b, nt = N.wifi, N.bt, y.notifications
local WIDTH = 350
local kontrol, wifi, bluetooth, audio

local function back(panel)
  return U.round("chevron-left", function() panel():close(); kontrol:open() end, "Controls")
end
-- baris daftar yang sama untuk jaringan dan perangkat
local function item(p)
  p.height, p.padding, p.gap, p.radius, p.transition = 50, { 0, 8, 0, 14 }, 12, U.CARD, 120
  p.bg, p.hover = p.active and U.soft or U.tile, { bg = p.active and U.soft or U.tile_hover }
  p.active = nil
  return y.row(p)
end

---------------------------------------------------------------- WiFi
local function net_row(n)
  local asking = function() return w.ask == n.ssid end
  return y.column { gap = 0,
    item { active = n.connected, on_click = function() N.wifi_click(n) end,
      U.icon(function() local s = n.signal; return s >= 75 and "wifi-4" or s >= 50 and "wifi-3" or s >= 25 and "wifi-2" or "wifi-1" end, 20),
      y.column { grow = 1, y.text { text = n.ssid, weight = n.connected and "bold" or "normal" },
        y.text { size = 10, fg = T.on_surface_variant, visible = function() return n.connected or w.busy == n.ssid end,
          text = function() return w.busy == n.ssid and "Connecting…" or "Connected" end } },
      n.secured and U.icon("lock", 15, T.on_surface_variant), y.box { width = 4 } },
    y.column { padding = { 8, 4, 6, 4 }, gap = 6, visible = asking, children = function()
      if not asking() then return {} end
      return {
        y.text { text = function() return w.error or "Password, then Enter" end, size = 11, fg = function() return w.error and T.error or T.on_surface_variant end },
        y.input { password = true, bg = y.alpha(T.on_surface, 0.1), radius = U.ROW, padding = { 10, 14 }, placeholder = "Password", placeholder_fg = T.on_surface_variant,
          autofocus = true, on_submit = function(p) if p ~= "" then N.wifi_join(n, p) end end } }
    end } }
end
wifi = U.corner("network", { on_close = function() w.ask, w.error = false, false end, build = function()
  N.wifi_rescan()
  return U.card { width = WIDTH, padding = 14, gap = 12,
    U.header("Wi-Fi", function() return not w.powered and "Off" or w.ssid or "Not connected" end, back(function() return wifi end),
      U.round("refresh", N.wifi_rescan, "Scan"), U.switch(function() return w.powered end, N.wifi_toggle)),
    y.scroll { max_height = 340, gap = 6, children = function()
      local r = {}
      if w.powered then for i, n in ipairs(w.list) do r[i] = net_row(n) end end
      if #r == 0 then r[1] = U.empty(w.powered and "wifi-0" or "wifi-off", w.powered and "No networks found" or "Wi-Fi is off") end
      return r
    end } }
end })

---------------------------------------------------------------- Bluetooth
local function bt_icon(i)
  return i:find("phone") and "phone" or (i:find("audio") or i:find("head")) and "headphones" or i:find("computer") and "computer"
    or i:find("keyboard") and "keyboard" or i:find("mouse") and "mouse" or "bluetooth"
end
local function connected_name()
  for _, d in ipairs(b.list) do if d.connected then return d.name end end
end
bluetooth = U.corner("controls", { on_close = function() N.bt_scan(false) end, build = function()
  N.bt_scan(true)
  return U.card { width = WIDTH, padding = 14, gap = 12,
    U.header("Bluetooth", function() return not b.present and "No adapter" or not b.powered and "Off" or connected_name() or "Not connected" end,
      back(function() return bluetooth end), U.switch(function() return b.powered end, N.bt_toggle)),
    y.scroll { max_height = 340, gap = 6, children = function()
      local r = {}
      if b.powered then
        for i, d in ipairs(b.list) do
          r[i] = item { active = d.connected, on_click = function() N.bt_click(d) end, U.icon(bt_icon(d.icon), 20),
            y.column { grow = 1, y.text { text = d.name, weight = d.connected and "bold" or "normal" },
              y.text { size = 10, fg = T.on_surface_variant,
                text = function() return b.busy == d.path and "Please wait…" or d.connected and "Connected" or d.paired and "Paired" or "New device" end } },
            d.paired and y.row { width = 28, height = 28, radius = 14, justify = "center", bg = "#00000000", hover = { bg = T.error_container },
              tooltip = "Forget", on_click = function() N.bt_forget(d) end, U.icon("close", 16, T.on_surface_variant) } }
        end
      end
      if #r == 0 then r[1] = U.empty(b.powered and "bluetooth" or "bluetooth-off", not b.present and "No adapter" or b.powered and "Searching…" or "Bluetooth is off") end
      return r
    end } }
end })

---------------------------------------------------------------- Audio
local dev = y.state { sink = {}, source = {} }
local function devices(kind)
  y.spawn("LC_ALL=C pactl get-default-" .. kind .. "; LC_ALL=C pactl -f json list " .. kind .. "s", function(out)
    local def, js = out:match("^([^\n]*)\n(.*)$")
    local r = {}
    for _, d in ipairs(js and y.json.decode(js) or {}) do
      if not d.name:match("%.monitor$") then r[#r + 1] = { name = d.name, label = d.description or d.name, active = d.name == def } end
    end
    dev[kind] = r
  end)
end
local function output_name()
  for _, d in ipairs(dev.sink) do if d.active then return d.label end end
  return "Output"
end
audio = U.corner("controls", { build = function()
  devices "sink"; devices "source"
  local function section(title, kind, icon)
    return y.column { gap = 6, y.text { text = title, size = 11, weight = "bold", fg = T.on_surface_variant, padding = { 0, 4 } },
      y.column { gap = 6, children = function()
        local r = {}
        for i, d in ipairs(dev[kind]) do
          r[i] = item { active = d.active, on_click = function() y.spawn("pactl set-default-" .. kind .. " " .. U.q(d.name), function() devices(kind) end) end,
            U.icon(icon, 19), y.text { text = d.label, size = 12, grow = 1 }, d.active and U.icon("check", 17), y.box { width = 4 } }
        end
        if #r == 0 then r[1] = y.text { text = "None", size = 11, fg = T.on_surface_variant, padding = 8 } end
        return r
      end } }
  end
  return U.card { width = WIDTH, padding = 14, gap = 12, U.header("Audio", output_name, back(function() return audio end)),
    section("Output", "sink", "speaker"), section("Input", "source", "mic") }
end })

---------------------------------------------------------------- control center
local night = y.persist("night", { on = false }, { disk = false })
local function apply_night() y.exec(night.on and ("redshift -P -O %d -b %.2f"):format(L.night, S.malam_terang) or "redshift -x") end
local function toggle_night() night.on = not night.on; apply_night() end

-- t = { icon, title, note, on, toggle, open }; salah satu dari toggle/open boleh kosong
local function tile(t)
  local on = t.on or function() return false end
  local fg = function() return on() and U.on_active or T.on_surface end
  return y.row { height = 62, radius = U.CARD, padding = { 0, 10, 0, 11 }, gap = 10, transition = 150, on_click = t.open or t.toggle,
    bg = function() return on() and U.active or U.tile end, hover = { bg = function() return on() and y.mix(U.active, U.base, 0.12) or U.tile_hover end },
    y.row { width = 38, height = 38, radius = 19, justify = "center", on_click = t.toggle or t.open, transition = 150,
      bg = function() return on() and y.alpha(U.on_active, 0.12) or U.tile end, U.icon(t.icon, 20, fg) },
    y.column { grow = 1, gap = 2, U.text(t.title, 12, { weight = "bold", max_width = 92, fg = fg }),
      U.text(t.note, 10, { max_width = 92, fg = function() return on() and y.alpha(U.on_active, 0.8) or U.muted end }) } }
end

kontrol = U.corner("controls", { build = function()
  devices "sink"
  local function go(p) return function() kontrol:close(); p:open() end end
  local sliders = { gap = 8 }
  if y.backlight.level then
    sliders[1] = U.slider(function() local v = y.backlight.level or 1; return v <= 0.33 and "brightness-low" or v <= 0.66 and "brightness-medium" or "brightness-high" end,
      function() return y.backlight.level end, function(v) y.backlight:set(math.max(0.01, v)) end)
  end
  sliders[#sliders + 1] = U.slider(function() return y.audio.muted and "volume-off" or "volume-high" end, function() return y.audio.volume end, function(v) y.audio:set(v) end,
    function() y.audio:toggle_mute() end)
  return U.card { width = WIDTH, padding = 14, gap = 12,
    U.header("Controls", function()
        local n = y.sys.battery
        return n and ("Battery %d%%%s"):format(n, y.sys.charging and ", charging" or "") or os.date("%A, %d %B")
      end, false,
      U.round("gear", function() kontrol:close(); require("panel.setelan").open() end, "Settings"),
      U.round("lock", function() kontrol:close(); U.lock() end, "Lock"), U.round("power", function() kontrol:close(); require("panel.daya"):open() end, "Power")),
    y.grid { columns = 2, gap = 8,
      tile { icon = N.wifi_icon, title = "Wi-Fi", on = function() return w.powered end, toggle = N.wifi_toggle, open = go(wifi),
        note = function() return not w.powered and "Off" or w.ssid or w.wired and "Wired" or "Not connected" end },
      tile { icon = N.bt_icon, title = "Bluetooth", on = function() return b.powered end, toggle = N.bt_toggle, open = go(bluetooth),
        note = function() return not b.present and "No adapter" or not b.powered and "Off" or connected_name() or "On" end },
      tile { icon = "night", title = "Night mode", on = function() return night.on end, toggle = toggle_night, note = function() return night.on and "On" or "Off" end },
      tile { icon = function() return nt.dnd and "bell-off" or "bell" end, title = "Quiet", on = function() return nt.dnd end,
        toggle = function() nt.dnd = not nt.dnd end, note = function() return nt.dnd and "On" or "Off" end },
      tile { icon = "speaker", title = "Audio", open = go(audio), note = output_name },
      tile { icon = "eyedropper", title = "Color picker", open = function() kontrol:close(); y.exec(S.color_picker) end, note = "Pick a color" } },
    y.column(sliders) }
end })
kontrol.wifi = wifi
kontrol.night_changed = function() if night.on then apply_night() end end        -- suhu diubah dari Settings
y.on("control", function() kontrol:toggle() end)
return kontrol
