-- jaringan.lua — status & aksi WiFi (nmcli) dan Bluetooth (BlueZ lewat D-Bus).
-- Tidak ada daemon Python/bash: perubahan datang dari sinyal D-Bus.
local y = yazna
local U = require "ui"
local N = {}

---------------------------------------------------------------- WiFi
local w = y.state { powered = false, ssid = false, signal = 0, wired = false, list = {}, busy = false, ask = false, error = false }
N.wifi = w

-- nmcli -t memisahkan dengan ':' dan menulis ':' di dalam nilai sebagai '\:'
local function fields(l)
  local r, cur, i = {}, "", 1
  while i <= #l do
    local c = l:sub(i, i)
    if c == "\\" then cur = cur .. l:sub(i + 1, i + 1); i = i + 1
    elseif c == ":" then r[#r + 1] = cur; cur = ""
    else cur = cur .. c end
    i = i + 1
  end
  r[#r + 1] = cur
  return r
end

local function wifi_read(rescan)
  y.spawn("export LC_ALL=C; nmcli radio wifi; nmcli -t -f TYPE,STATE dev; echo --; nmcli -t -f ACTIVE,SIGNAL,SECURITY,SSID dev wifi list --rescan "
    .. (rescan and "yes" or "no") .. " 2>/dev/null", function(out)
    local first, rest = out:match("^([^\n]*)\n?(.*)$")
    w.powered = first == "enabled"
    local dev, aps = rest:match("^(.-)%-%-\n?(.*)$")
    w.wired = (dev or ""):find("ethernet:connected", 1, true) ~= nil
    local list, seen, ssid, sig = {}, {}, false, 0
    for l in (aps or ""):gmatch("[^\n]+") do
      local f = fields(l)
      local on, name = f[1] == "yes", f[4]
      if on then ssid, sig = name, tonumber(f[2]) or 0 end
      if name and name ~= "" and (not seen[name] or on) then
        local item = seen[name] or {}
        if not seen[name] then list[#list + 1] = item; seen[name] = item end
        item.ssid, item.signal, item.secured, item.connected = name, tonumber(f[2]) or 0, f[3] ~= "" and f[3] ~= "--", on
      end
    end
    table.sort(list, function(a, b)
      if a.connected ~= b.connected then return a.connected end
      return a.signal > b.signal
    end)
    w.ssid, w.signal, w.list = ssid, sig, list
  end)
end

-- banyak sinyal datang beruntun saat menyambung; cukup baca sekali
local pending
local function wifi_soon()
  if pending then pending() end
  pending = y.after(0.4, function() pending = nil; wifi_read(false) end)
end
y.bus.on { bus = "system", path = "/org/freedesktop/NetworkManager", iface = "org.freedesktop.DBus.Properties", member = "PropertiesChanged", fn = wifi_soon }
wifi_read(false)
y.every(60, function() wifi_read(false) end)          -- kekuatan sinyal

function N.wifi_rescan() wifi_read(true) end
function N.wifi_toggle() y.spawn("nmcli radio wifi " .. (w.powered and "off" or "on"), wifi_soon) end

local function join(net, password)
  w.busy, w.ask, w.error = net.ssid, false, false
  local id = U.q(net.ssid)
  local cmd = password and "nmcli connection delete id " .. id .. " >/dev/null 2>&1; nmcli device wifi connect " .. id .. " password " .. U.q(password)
    or net.secured and "nmcli connection up id " .. id
    or "nmcli connection up id " .. id .. " || nmcli device wifi connect " .. id
  y.spawn("export LC_ALL=C; " .. cmd .. " 2>&1", function(out, code)
    w.busy = false
    if code == 0 then U.notify("WiFi connected", net.ssid)
    elseif net.secured and not password then w.ask = net.ssid                    -- jaringan baru, atau password lama salah
    else w.ask, w.error = net.secured and net.ssid or false, "Failed. Check the password or signal." end
    wifi_read(false)
  end)
end
function N.wifi_click(net)
  if w.busy then return end
  if net.connected then y.spawn("nmcli connection down id " .. U.q(net.ssid), wifi_soon)
  elseif w.ask == net.ssid then w.ask = false
  else join(net) end
end
N.wifi_join = join

function N.wifi_icon()
  if not w.powered then return "wifi-off" end
  if not w.ssid then return w.wired and "ethernet" or "wifi-0" end
  local s = w.signal
  return s <= 20 and "wifi-0" or s <= 40 and "wifi-1" or s <= 60 and "wifi-2" or s <= 80 and "wifi-3" or "wifi-4"
end

---------------------------------------------------------------- Bluetooth
local b = y.state { present = false, powered = false, connected = false, scanning = false, list = {}, busy = false }
N.bt = b
local adapter
local PROPS = "org.freedesktop.DBus.Properties"

local function bt_read()
  y.bus.call { bus = "system", dest = "org.bluez", path = "/", iface = "org.freedesktop.DBus.ObjectManager", member = "GetManagedObjects",
    reply = function(ok, objs)
      if not ok then b.present, b.powered, b.list = false, false, {}; return end
      adapter = nil
      local list, any = {}, false
      for path, ifs in pairs(objs) do
        local a, d = ifs["org.bluez.Adapter1"], ifs["org.bluez.Device1"]
        if a and (not adapter or path < adapter) then adapter = path; b.powered, b.scanning = a.Powered == true, a.Discovering == true end
        if d and d.Name then
          any = any or d.Connected == true
          list[#list + 1] = { path = path, name = d.Name, icon = d.Icon or "", connected = d.Connected == true, paired = d.Paired == true }
        end
      end
      table.sort(list, function(p, q)
        if p.connected ~= q.connected then return p.connected end
        if p.paired ~= q.paired then return p.paired end
        return p.name < q.name
      end)
      b.present, b.connected, b.list = adapter ~= nil, any, list
    end }
end
local bt_pending
local function bt_soon()
  if bt_pending then return end
  bt_pending = y.after(0.3, function() bt_pending = nil; bt_read() end)
end
local function bluez(_, path) if path:match("^/org/bluez") or path == "/" then bt_soon() end end
y.bus.on { bus = "system", sender = "org.bluez", iface = PROPS, member = "PropertiesChanged", fn = function() end, raw = bluez }
for _, m in ipairs { "InterfacesAdded", "InterfacesRemoved" } do
  y.bus.on { bus = "system", sender = "org.bluez", iface = "org.freedesktop.DBus.ObjectManager", member = m, fn = function() end, raw = bluez }
end
bt_read()

local function dev(path, member, done)
  y.bus.call { bus = "system", dest = "org.bluez", path = path, iface = "org.bluez.Device1", member = member, reply = done }
end
function N.bt_toggle()
  if not adapter then return end
  y.bus.call { bus = "system", dest = "org.bluez", path = adapter, iface = PROPS, member = "Set", sig = "ssv",
    args = { "org.bluez.Adapter1", "Powered", { "b", not b.powered } }, reply = bt_soon }
end
-- pencarian berhenti sendiri saat koneksi D-Bus pemintanya putus, jadi harus diminta oleh proses yang tetap hidup
function N.bt_scan(on)
  if adapter and b.powered then
    y.bus.call { bus = "system", dest = "org.bluez", path = adapter, iface = "org.bluez.Adapter1", member = on and "StartDiscovery" or "StopDiscovery" }
  end
end
function N.bt_click(d)
  b.busy = d.path
  local function done(ok, err) b.busy = false; if not ok then U.notify("Bluetooth", d.name .. ": " .. tostring(err)) end bt_soon() end
  if d.connected then dev(d.path, "Disconnect", done)
  elseif d.paired then dev(d.path, "Connect", done)
  else dev(d.path, "Pair", function(ok, err) if ok then dev(d.path, "Connect", done) else done(ok, err) end end) end
end
function N.bt_forget(d)
  y.bus.call { bus = "system", dest = "org.bluez", path = adapter, iface = "org.bluez.Adapter1", member = "RemoveDevice", sig = "o", args = { d.path }, reply = bt_soon }
end
function N.bt_icon() return b.connected and "bluetooth-connected" or b.powered and "bluetooth" or "bluetooth-off" end

return N
