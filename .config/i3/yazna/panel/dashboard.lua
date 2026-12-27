-- panel/dashboard.lua — ringkasan hari ini dan keadaan laptop. Klik jam atau judul window di bar.   yazna msg dashboard
local y = yazna
local T, U, S, W = require "tema", require "ui", require "pengaturan", require "cuaca"
local st = y.persist("dashboard-i3", { tab = "Today" }, { disk = false })
local G, LEFT, MID, RIGHT = 10, 220, 296, 220             -- jarak antar kartu dan lebar tiap kolom
local TALL, ROW = 296, 60                                  -- tinggi baris utama (sama dengan MID: kalendernya persegi) dan baris info
local CLOCK, PALETTE = 112, 92
local panel

local function card(p) p.radius, p.bg = U.CARD, p.bg or U.plate; return y.column(p) end
local function trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

---------------------------------------------------------------- Today
local function clock()                    -- satu-satunya kartu berwarna penuh: jam
  return card { height = CLOCK, bg = U.active, justify = "center", align = "center", gap = 2,
    U.text(y.clock(require("jam").time(true)), 44, { weight = "bold", fg = U.on_active }), U.text(y.clock("%A, %d %B"), 12, { fg = y.alpha(U.on_active, 0.8) }) }
end
local function weather()
  local days = function()
    local r = {}
    for i, d in ipairs(W.data.days) do if i <= 4 then r[#r + 1] = y.column { grow = 1, align = "center", gap = 6, U.note(d.name, 11), U.icon(W.icon(d.code), 20), U.text(("%.0f°"):format(d.max), 12, { weight = "bold" }) } end end
    return r
  end
  return card { height = TALL - CLOCK - G, padding = { 0, 12 }, gap = 11, justify = "center",
    y.column { gap = 4, align = "center",
      y.row { gap = 10, U.icon(W.now, 34, T.primary), U.text(function() return W.ready() and ("%.0f°"):format(W.data.temp) or "--" end, 30, { weight = "bold" }) },
      y.row { gap = 5, U.text(function() return W.ready() and W.desc() or "No data" end, 11, { weight = "bold" }), U.note("in " .. S.kota, 11) } },
    y.row { padding = { 0, 6 }, y.box { grow = 1, height = 1, bg = U.edge } },
    y.row { uniform = true, children = days } }
end

local cal = y.state { shift = 0 }
local function calendar()
  local function first() local t = os.date("*t"); return os.time { year = t.year, month = t.month + cal.shift, day = 1, hour = 12 } end
  return card { height = TALL, padding = { 0, 14 }, gap = 4, justify = "center", on_scroll = function(e) cal.shift = cal.shift - e.dir end,
    y.row { height = 34, U.icon_button("chevron-left", 16, function() cal.shift = cal.shift - 1 end),
      y.row { grow = 1, justify = "center", gap = 7, on_click = function() cal.shift = 0 end,
        U.text(function() return os.date("%B", first()) end, 14, { weight = "bold" }), U.note(function() return os.date("%Y", first()) end, 14) },
      U.icon_button("chevron-right", 16, function() cal.shift = cal.shift + 1 end) },
    y.column { children = function()
      local at, today = first(), os.date("*t")
      local f, rows, head = os.date("*t", at), { gap = 2 }, { uniform = true, height = 26 }
      for i, d in ipairs { "S", "M", "T", "W", "T", "F", "S" } do head[i] = y.row { grow = 1, justify = "center", U.note(d, 11, { weight = "bold" }) } end
      rows[1] = y.row(head)
      local weeks = math.ceil((f.wday - 1 + os.date("*t", os.time { year = f.year, month = f.month + 1, day = 0, hour = 12 }).day) / 7)
      for wk = 0, weeks - 1 do              -- hanya minggu yang ada di bulan ini
        local r = { uniform = true, height = weeks > 5 and 33 or 40 }
        for i = 1, 7 do
          local d = os.date("*t", at + (wk * 7 + i - f.wday) * 86400)
          local inside, now = d.month == f.month, d.day == today.day and d.month == today.month and d.year == today.year
          r[i] = y.row { grow = 1, justify = "center", y.row { width = 31, height = 31, radius = 15.5, justify = "center", bg = now and U.active or U.clear,
            U.text(d.day, 12, { weight = now and "bold" or "normal", fg = now and U.on_active or inside and T.on_surface or y.alpha(T.outline, 0.5) }) } }
        end
        rows[#rows + 1] = y.row(r)
      end
      return rows
    end } }
end

local function media()
  local m = y.media
  local w, h = RIGHT, TALL - PALETTE - G
  local PICTURE = math.floor(w * 9 / 16) + 2
  local function skip(icon, fn) return U.round(icon, function() fn() end, nil, nil, 34) end
  local has = function() return (m.title or "") ~= "" end
  return y.stack { width = w, height = h, radius = U.CARD, bg = U.plate,
    -- gambarnya hanya setinggi 16:9, tidak setinggi kotak: tidak perlu diperbesar jauh, dan bagian bawahnya toh memudar
    y.image { place = "top", width = w, height = PICTURE, radius = U.CARD + 2, fit = "cover", visible = has, src = function() return m.art or S.sampul end },
    y.canvas { visible = has, draw = function(c, cw, ch)
      local solid, stops, title = y.mix(U.base, T.on_surface, T.pick(0.075, 0.05)), {}, 88 / h        -- warna kartu; sudah menutup 88% saat sampai di judul
      for i = 0, 15 do
        local t = i / 15
        stops[i + 1] = y.alpha(solid, t >= PICTURE / h - 0.05 and 1 or t >= title and 0.88 + 0.12 * (t - title) / (PICTURE / h - 0.05 - title) or math.max(0.03, 0.88 - (title - t) / 0.34 * 0.85))
      end
      c:linear(0, 0, 0, ch, unpack(stops)):rrect(0, 0, cw, ch, U.CARD):fill()
    end },
    y.row { place = "center", padding = { 0, 0, 78, 0 }, visible = function() return not has() end, U.icon("music", 40, T.outline_variant) },
    y.column { place = "bottom", width = w, padding = { 0, 14, 16, 14 }, gap = 3, align = "center",
      U.text(function() return has() and m.title or "Nothing playing" end, 13, { weight = "bold", max_width = w - 28 }),
      U.note(function() return m.artist or "" end, 11, { max_width = w - 28, visible = function() return has() and (m.artist or "") ~= "" end }),
      y.row { gap = 8, padding = { 9, 0, 0, 0 }, skip("previous", m.previous),
        y.row { width = 56, height = 34, radius = 17, justify = "center", bg = U.active, on_click = function() m.toggle() end, U.icon(function() return m.playing and "pause" or "play" end, 20, U.on_active) }, skip("next", m.next) } } }
end
-- lima warna asli dari wallpaper. Klik = salin kode hex-nya.
local swatch = y.persist("palette-i3", { from = false, list = {} })
local shown = y.state { hex = false, copied = false }
local function read_palette()
  local w = T.wallpaper
  if not w or swatch.from == w and #swatch.list > 0 then return end
  local small = os.getenv("HOME") .. "/.cache/yazna/palette.png"          -- dibaca dari salinan kecil, supaya wallpaper 4K tidak memakan memori
  y.spawn("command -v magick >/dev/null && M=magick || M=convert; nice $M " .. U.q(w) .. "'[0]' -resize 160x160 -depth 8 " .. U.q(small), function(_, code)
    local got = code == 0 and y.palette(small, 5)
    if got and #got > 0 then swatch.list, swatch.from = got, w end
  end)
end
local function palette()
  read_palette()
  local clear
  return card { height = PALETTE, padding = { 0, 18 }, gap = 11, justify = "center",
    y.row { height = 30, justify = "between", children = function()
      local r = {}
      for i, c in ipairs(swatch.list) do
        local hex = c:sub(1, 7):upper()
        r[i] = y.row { width = 30, height = 30, radius = 15, justify = "center", bg = hex, border = y.alpha(T.on_surface, 0.22), scale = 1, hover = { scale = 1.14 }, transition = 130,
          on_enter = function() shown.hex = hex end, on_leave = function() if shown.hex == hex then shown.hex = false end end,
          on_click = function()
            y.exec("printf %s " .. U.q(hex) .. " | xclip -selection clipboard")
            shown.copied = hex
            if clear then clear() end
            clear = y.after(1.4, function() shown.copied = false end)
          end,
          y.row { visible = function() return shown.copied == hex end, U.icon("check", 16, U.contrast(hex, "#ffffff") > 2.6 and "#ffffff" or "#000000") } }
      end
      return r
    end },
    y.row { justify = "center", U.text(function() return shown.copied and "Copied " .. shown.copied or shown.hex or "Wallpaper colors" end, 11, { weight = "bold",
      fg = function() return (shown.copied or shown.hex) and T.on_surface or U.muted end }) } }
end

-- ikon, lalu keterangan di atas nilainya. Dipakai cuaca hari ini dan info laptop.
local function fact(icon, name, value, max)
  return y.row { gap = 11, U.icon(icon, 22, T.primary), y.column { gap = 2, U.note(name, 11, { max_width = max }), U.text(value, 13, { weight = "bold", max_width = max }) } }
end
local function details()                  -- cuaca hari ini
  local c = W.data
  local function tile(icon, name, k, fmt)
    return card { grow = 1, height = ROW, justify = "center", y.row { justify = "center", fact(icon, name, function() return c[k] and fmt:format(c[k]) or "--" end) } }
  end
  return y.row { uniform = true, gap = G, tile("feels", "Feels like", "feels", "%.0f°"), tile("humidity", "Humidity", "humidity", "%d%%"), tile("wind", "Wind", "wind", "%.0f km/h"),
    tile("rain-chance", "Rain", "rain", "%d%%"), tile("sunrise", "Sunrise", "sunrise", "%s"), tile("sunset", "Sunset", "sunset", "%s") }
end

---------------------------------------------------------------- System
local disk = y.state { used = 0, total = 0 }
local function read_disk()
  y.spawn("LC_ALL=C df -Pk /", function(out)
    local total, used = out:match("\n%S+%s+(%d+)%s+(%d+)")
    if total then disk.total, disk.used = total / 1048576, used / 1048576 end
  end)
end
local info = y.state { gpu = "…", disk = "", packages = "…" }
local function dmi(k) return trim(y.read("/sys/class/dmi/id/" .. k)) end
local PAD, TOP = 18, 152                  -- jarak isi ke tepi kartu, dan tinggi kartu info laptop
local function battery_health()           -- kapasitas sekarang dibanding saat baru
  for _, d in ipairs(y.files("/sys/class/power_supply") or {}) do
    if d:match("^BAT") then
      local function get(k) return tonumber(y.read("/sys/class/power_supply/" .. d .. "/" .. k) or "") end
      local now, new = get "energy_full" or get "charge_full", get "energy_full_design" or get "charge_full_design"
      local part = now and new and new > 0 and now / new or 0
      return part > 0 and ("%.0f%%"):format(math.min(100, part * 100)) or "Unknown"
    end
  end
  return "No battery"
end
local function laptop()
  local model = dmi "product_name"
  if model == "" or model:find("System Product", 1, true) then model = dmi "board_name" end
  local cpu = trim((y.read("/proc/cpuinfo") or ""):match("model name%s*:%s*([^\n]*)")):gsub("%(R%)", ""):gsub("%(TM%)", ""):gsub("CPU ", ""):gsub("%s*@.*", ""):gsub("^Intel ", "")
  if info.gpu == "…" then
    y.spawn("lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -n1 | cut -d: -f3-; echo rot=$(cat /sys/block/$(lsblk -no PKNAME \"$(df -P / | awk 'NR==2 {print $1}')\" 2>/dev/null | head -n1)/queue/rotational 2>/dev/null); echo pkg=$(pacman -Qq 2>/dev/null | wc -l)", function(out)
      local gpu, rot, count = out:match("^([^\n]*)"), out:match("rot=(%d)"), out:match("pkg=(%d+)")
      gpu = trim((gpu and not gpu:match("^rot=") and gpu or ""):gsub("Corporation ", ""):gsub("%(rev.*", ""))
      info.gpu, info.disk = gpu:match("%[(.-)%]") or gpu ~= "" and gpu or "Unknown", rot == "1" and " HDD" or rot == "0" and " SSD" or ""
      info.packages = count and count ~= "0" and count or "Unknown"
    end)
  end
  local os_name = (y.read("/etc/os-release") or ""):match('PRETTY_NAME="?([^"\n]*)') or "Linux"
  local kernel = trim(y.read("/proc/sys/kernel/osrelease"))
  local mon = y.monitors()[1]
  -- empat kolom selebar isinya, dibagi rata: kolom pertama menyentuh tepi kiri dan yang terakhir tepi kanan
  local function pair(a, b) return y.column { gap = 16, fact(a[1], a[2], a[3], 150), fact(b[1], b[2], b[3], 150) } end
  return card { padding = { PAD - 2, PAD }, gap = 16, height = TOP, justify = "center",
    y.row { gap = 11, U.icon("laptop", 22, T.primary), U.text(model ~= "" and model or "Unknown model", 15, { weight = "bold", grow = 1 }), U.note(mon.width .. " × " .. mon.height, 12) },
    y.row { justify = "between",
      pair({ "chip", "Processor", cpu ~= "" and cpu or "Unknown" }, { "arch", "System", os_name }),
      pair({ "monitor", "Graphics", function() return info.gpu end }, { "kernel", "Kernel", kernel }),
      pair({ "memory", "Memory", function() return ("%.1f GB"):format(y.sys.mem_total) end }, { "packages", "Packages", function() return info.packages end }),
      pair({ "disk", "Storage", function() return ("%.0f GiB%s"):format(disk.total, info.disk) end }, { "battery-6", "Battery health", battery_health() }) } }
end

local HALF = TALL + ROW - TOP            -- tinggi baris bawah
local function ring(color, name, detail, level)
  local hot = function() return level() >= 0.9 and T.error or color end
  return y.column { grow = 1, align = "center", gap = 7,
    y.stack { width = 100, height = 100, y.arc { place = "fill", value = level, fg = hot, bg = U.tile_hover, thickness = 8 },
      U.text(function() return ("%.0f%%"):format(level() * 100) end, 17, { place = "center", weight = "bold", fg = function() return level() >= 0.9 and T.error or T.on_surface end }) },
    y.box { height = 2 }, U.text(name, 13, { weight = "bold" }), U.note(detail, 11) }
end
local function meters()
  local sys = y.sys
  return card { grow = 1, height = HALF, padding = { 0, 10 }, justify = "center", y.row { uniform = true,
    ring(T.primary, "CPU", function() return sys.temp and ("%.0f°C"):format(sys.temp) or "No sensor" end, function() return sys.cpu end),
    ring(T.primary, "Memory", function() return ("%.1f of %.1f GB"):format(sys.mem_used, sys.mem_total) end, function() return sys.mem end),
    ring(T.primary, "Disk", function() return ("%.0f GB free"):format(math.max(0, disk.total - disk.used)) end, function() return disk.total > 0 and disk.used / disk.total or 0 end) } }
end
-- aplikasi dengan memori terbanyak; proses bernama sama dijumlahkan
local top = y.state { list = {} }
local function read_top()
  y.spawn("ps -eo rss=,comm=", function(out)
    local sum, r = {}, {}
    for kb, name in out:gmatch("(%d+)%s+([^\n]+)") do name = trim(name); sum[name] = (sum[name] or 0) + tonumber(kb) end
    for k, v in pairs(sum) do r[#r + 1] = { name = k, mb = v / 1024 } end
    table.sort(r, function(a, b) return a.mb > b.mb end)
    for i = #r, 5, -1 do r[i] = nil end
    top.list = r
  end)
end
local function busiest()
  read_top()
  y.every(5, read_top)
  return card { grow = 1, height = HALF, padding = { 0, PAD }, gap = 14, justify = "center", U.text("Using the most memory", 13, { weight = "bold" }),
    y.column { gap = 14, children = function()
      local r, most = {}, top.list[1] and top.list[1].mb or 1
      for i, p in ipairs(top.list) do
        r[i] = y.column { gap = 5, y.row { U.text(p.name, 12, { grow = 1 }), U.note(p.mb >= 1024 and ("%.1f GB"):format(p.mb / 1024) or ("%.0f MB"):format(p.mb), 12) },
          y.bar { height = 4, radius = 2, bg = U.tile_hover, fg = T.primary, value = p.mb / most } }
      end
      return r
    end } }
end
local function system()
  return y.column { gap = G, laptop(), y.row { uniform = true, gap = G, meters(), busiest() } }
end

---------------------------------------------------------------- panel
local function today()
  return y.column { gap = G, y.row { gap = G, align = "start", y.column { width = LEFT, gap = G, clock(), weather() }, y.column { width = MID, calendar() }, y.column { width = RIGHT, gap = G, media(), palette() } }, details() }
end
local TABS = { { "Today", "dashboard", today }, { "System", "monitoring", system } }
local up = y.state { text = "" }
local function uptime()
  local t = tonumber((y.read("/proc/uptime") or "0"):match("^%d+")) or 0
  up.text = "i3, up for " .. (t >= 86400 and ("%d d %d h"):format(t / 86400, t / 3600 % 24) or ("%d h %d min"):format(t / 3600, t / 60 % 60))
end

panel = U.corner("clock", { on_close = function() cal.shift = 0 end,
  on_key = function(e)
    if e.key == "Right" or e.key == "Left" or e.key == "Tab" then st.tab = st.tab == "Today" and "System" or "Today"; return true end
  end,
  build = function()
    uptime(); read_disk(); W.fetch()
    y.every(30, uptime)
    local tabs = { gap = 4 }
    for i, t in ipairs(TABS) do tabs[i] = U.pill(t[2], t[1], function() return st.tab == t[1] end, function() st.tab = t[1] end) end
    return U.card { width = LEFT + MID + RIGHT + 2 * G + 32, padding = 16, gap = 14,
      y.row { height = 40, gap = 12, y.image { src = S.foto, width = 40, height = 40, radius = 20, fit = "cover" },
        y.column { grow = 1, gap = 2, U.text(U.user(), 14, { weight = "bold" }), U.note(function() return up.text end, 11) }, y.row(tabs) },
      y.column { height = TALL + G + ROW, children = function()
        for _, t in ipairs(TABS) do if t[1] == st.tab then return { t[3]() } end end
        return {}
      end } }
  end })
y.on("dashboard", function() panel:toggle() end)
return panel
