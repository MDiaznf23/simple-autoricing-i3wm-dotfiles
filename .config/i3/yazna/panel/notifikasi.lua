-- notifikasi.lua — pengganti dunst: popup di pojok kanan atas + pusat notifikasi.   yazna msg dnd
local y = yazna
local T, U, B = require "tema", require "ui", require "tata"
local nt = y.notifications
local panel = y.state { open = false }       -- popup di layar minggir selama pusat notifikasi terbuka
nt.timeout = { [0] = 4, [1] = 8, [2] = 0 }

---------------------------------------------------------------- popup
-- Ikon aplikasi di dalam cincin yang berkurang selama notifikasinya tampil. Pointer di atasnya menahan waktunya.
--   klik kiri: jalankan aksinya (atau tutup), tengah: tutup, kanan: tutup semua
local WIDE, PAD = 370, 16                 -- lebar kartu dan jarak tepinya
local TEXT = WIDE - 2 * PAD - 48 - 14     -- lebar teks: sisa setelah ikon dan jaraknya
local MOST = 4                            -- yang tampil sekaligus; sisanya menunggu di pusat notifikasi

local function app_name(n) local a = y.window_app(n.app); return a and a.name or n.app ~= "" and n.app or "System" end
local function badge(n)                   -- foto pengirim bila ada; bila tidak, ikon aplikasinya
  local photo = n.pixels or n.icon and not n.icon:find("/icons/", 1, true) and n.icon
  if photo then return y.image { place = "center", width = 36, height = 36, radius = 18, fit = "cover", src = not n.pixels and photo or nil, pixels = n.pixels or nil } end
  local a = y.window_app(n.app)
  local icon = n.icon or a and y.icon_path(a.icon, 26) or y.icon_path(n.app:lower(), 26)
  if icon then return y.image { place = "center", width = 26, height = 26, src = icon } end
  return y.row { place = "center", U.icon(n.urgency == 2 and "info" or "bell", 20, n.urgency == 2 and T.on_error_container or T.primary) }
end
local function short(s, most)             -- isi yang sangat panjang dipotong di batas kata
  s = s:gsub("%s+", " ")
  if #s <= most then return s end
  return s:sub(1, most):gsub("[\128-\255]*$", ""):gsub("%s+%S*$", ""):gsub("[%.,;:]+$", "") .. "…"
end

local function popup(n)
  local crit = n.urgency == 2
  local s = y.state { over = false, left = 1 }
  local card
  local total = n.duration == nil and (nt.timeout[n.urgency] or 0) or n.duration or 0
  if total > 0 then
    local passed, STEP = 0, 0.1
    y.effect(function() local _ = n.summary, n.body, n.value, n.time; passed = 0 end)      -- diperbarui aplikasinya: hitung dari awal
    y.every(STEP, function() y.untracked(function()
      if s.over and nt.hold then return end            -- hold ada mulai Yazna 0.4.11
      passed = passed + STEP
      s.left = math.max(0, 1 - passed / total)
    end) end)
  end
  local function button(a, first, w)
    return y.row { width = w, height = 32, radius = 16, padding = { 0, 10 }, justify = "center", transition = 120, bg = first and U.active or U.tile, hover = { bg = first and y.mix(U.active, U.base, 0.12) or U.tile_hover },
      on_click = function() nt:invoke(n.id, a.key) end, U.text(a.label, 11, { weight = "bold", max_width = w - 20, fg = first and U.on_active or T.on_surface }) }
  end
  local node = y.stack { width = WIDE, radius = U.PANEL, clip = true, shift_x = 36, opacity = 0, transition = 200, ref = function(c) card = c end,
    on_enter = function() s.over = true; if nt.hold then nt:hold(n.id, true) end end, on_leave = function() s.over = false; if nt.hold then nt:hold(n.id, false) end end,
    on_click = function(e)
      if e.button == 3 then for _, p in ipairs(nt.popups) do nt:dismiss(p.id) end
      elseif e.button == 1 and n.default then nt:invoke(n.id) else nt:dismiss(n.id) end
    end,
    U.sheet(U.PANEL),
    y.column { width = WIDE, padding = PAD, gap = 12, children = function()
      -- ikon dan teks selalu satu garis tengah; progres dan tombol punya baris sendiri selebar kartu
      local words = { width = TEXT, gap = 3,
        y.row { width = TEXT, height = 20, gap = 10,
          U.text(n.summary, 14, { grow = 1, weight = "bold", fg = crit and T.error or T.on_surface }),
          y.stack { height = 20,
            y.row { place = "right", height = 20, opacity = function() return s.over and 0 or 1 end, transition = 120, U.note(app_name(n), 11, { max_width = 96 }) },
            y.row { place = "right", width = 20, height = 20, radius = 10, justify = "center", bg = U.clear, hover = { bg = U.tile_hover }, opacity = function() return s.over and 1 or 0 end, transition = 120,
              on_click = function() nt:dismiss(n.id) end, U.icon("close", 14, U.muted) } } } }
      if n.body ~= "" then words[2] = U.note(short(n.body, 130), 12, { wrap = true, width = TEXT }) end
      local r = { y.row { gap = 14, align = "center",
        y.stack { width = 48, height = 48,
          y.box { place = "center", width = 40, height = 40, radius = 20, bg = crit and T.error_container or U.plate },
          y.arc { place = "fill", thickness = 2.5, bg = U.tile_hover, fg = crit and T.error or T.primary, value = function() return total > 0 and s.left or crit and 1 or 0 end },
          badge(n) },
        y.column(words) } }
      if n.value then r[#r + 1] = y.row { height = 14, gap = 10, y.bar { grow = 1, height = 5, radius = 2.5, bg = U.tile_hover, fg = T.primary, value = n.value }, U.note(math.floor(n.value * 100 + 0.5) .. "%", 11) } end
      if #n.actions > 0 then
        local many = math.min(3, #n.actions)
        local row = { gap = 8 }
        for i = 1, many do row[i] = button(n.actions[i], i == 1, math.floor((WIDE - 2 * PAD - 8 * (many - 1)) / many)) end
        r[#r + 1] = y.row(row)
      end
      return r
    end } }
  y.after(0.02, function() if card then card:set { shift_x = 0, opacity = 1 } end end)        -- masuk dari kanan
  return node
end
y.overlay { anchor = B.top() and "top-right" or "bottom-right", margin = { B.top() and B.gap() or 10, 10, B.top() and 10 or B.gap(), 0 }, when = function() return #nt.popups > 0 and not panel.open end, build = function()
  return y.column { gap = 8, each = { key = "id", build = popup, items = function()
    local r = {}
    for i = 1, math.min(MOST, #nt.popups) do r[i] = nt.popups[i] end
    return r
  end } }
end }
y.on("dnd", function() nt.dnd = not nt.dnd; return nt.dnd and "on" or "off" end)

---------------------------------------------------------------- pusat notifikasi
-- Satu kartu per aplikasi: yang terbaru terlihat, sisanya dibuka dengan klik judul kartunya.
local WIDTH = 350
local st = y.state { open = {}, now = os.time() }       -- open: aplikasi yang kartunya terbuka

local function all()                    -- yang masih tampil di layar ikut terdaftar
  local r = {}
  for _, n in ipairs(nt.popups) do r[#r + 1] = n end
  for _, n in ipairs(nt.history) do r[#r + 1] = n end
  return r
end
local function groups()
  local list, by = {}, {}
  for _, n in ipairs(all()) do
    local g = by[n.app]
    if not g then g = { app = n.app, items = {} }; by[n.app] = g; list[#list + 1] = g end
    g.items[#g.items + 1] = n
  end
  return list
end
local function remove(items)
  local gone = {}
  for _, n in ipairs(items) do gone[n.id] = true; nt:dismiss(n.id) end
  local r = {}
  for _, n in ipairs(nt.history) do if not gone[n.id] then r[#r + 1] = n end end
  nt.history = r
end
local function toggle(app)
  local o = {}
  for k, v in pairs(st.open) do o[k] = v end
  o[app] = not o[app] or nil
  st.open = o
end

local function ago(t)
  local d = math.max(0, st.now - t)
  if d < 60 then return "now" elseif d < 3600 then return math.floor(d / 60) .. "m" elseif d < 86400 then return math.floor(d / 3600) .. "h" end
  return os.date("%d %b", t)
end
local function app_icon(name)
  local a = y.window_app(name)
  local icon = a and y.icon_path(a.icon, 20) and a.icon or y.icon_path(name:lower(), 20) and name:lower()
  return icon and y.icon(icon, 20) or U.icon("bell", 18, T.on_surface_variant)
end
local function small(icon, fn, tip)
  return y.row { width = 24, height = 24, radius = 12, justify = "center", bg = "#00000000", hover = { bg = y.alpha(T.on_surface, 0.12) }, transition = 100,
    tooltip = tip, on_click = fn, U.icon(icon, 15, T.on_surface_variant) }
end

-- klik: jalankan aksi bawaan notifikasinya, atau munculkan window aplikasinya
local center
local function open(n, live)
  if live and n.default then nt:invoke(n.id); center:close(); return end
  local want = n.app:lower()
  for _, w in ipairs(y.wm.windows) do
    if w.class ~= "" and (w.class:lower():find(want, 1, true) or want:find(w.class:lower(), 1, true)) then
      center:close()
      y.wm.focus(w.id)
      return
    end
  end
end

local function entry(n, live)
  local photo = n.icon and not n.icon:find("/icons/", 1, true) and n.icon      -- foto pengirim, sampul, tangkapan layar
  local crit = n.urgency == 2
  local buttons = { gap = 6, padding = { 5, 0, 1, 0 } }
  if live then
    for i, a in ipairs(n.actions) do
      buttons[i] = y.row { padding = { 5, 12 }, radius = 13, bg = y.alpha(T.primary, 0.18), hover = { bg = y.alpha(T.primary, 0.32) },
        on_click = function() nt:invoke(n.id, a.key) end, y.text { text = a.label, size = 11 } }
    end
  end
  return y.row { padding = { 7, 6, 7, 10 }, gap = 10, radius = 10, align = "start", transition = 100,
    bg = crit and T.error_container or "#00000000", hover = { bg = crit and T.error_container or y.alpha(T.on_surface, 0.06) },
    on_click = function(e) if e.button == 2 then remove { n } else open(n, live) end end,
    photo and y.image { src = photo, width = 36, height = 36, radius = 10, fit = "cover" },
    y.column { grow = 1, gap = 2,
      y.text { text = n.summary, size = 12, weight = "bold", fg = crit and T.on_error_container or T.on_surface },
      n.body ~= "" and y.text { text = n.body, size = 11, wrap = true, width = WIDTH - 110 - (photo and 46 or 0),
        fg = crit and T.on_error_container or T.on_surface_variant },
      #buttons > 0 and y.row(buttons) },
    y.text { text = function() return ago(n.time) end, size = 10, padding = { 2, 0 }, fg = crit and T.on_error_container or T.on_surface_variant },
    small("close", function() remove { n } end) }
end

local function card(g)
  local live = {}
  for _, n in ipairs(nt.popups) do live[n.id] = true end
  local count, opened = #g.items, st.open[g.app]
  local r = { bg = U.plate, radius = U.CARD, padding = 6, gap = 2,
    y.row { height = 32, padding = { 0, 0, 0, 10 }, gap = 9, radius = 10, on_click = function() if count > 1 then toggle(g.app) end end,
      app_icon(g.app), y.text { text = g.app, size = 11, fg = T.on_surface_variant, max_width = 180 },
      count > 1 and y.row { height = 18, radius = 9, padding = { 0, 7 }, bg = y.alpha(T.primary, 0.2), y.text { text = count, size = 10, weight = "bold" } },
      y.box { grow = 1 },
      count > 1 and small(opened and "chevron-up" or "chevron-down", function() toggle(g.app) end),
      count > 1 and small("clear-all", function() remove(g.items) end, "Clear " .. g.app) } }
  for i = 1, opened and count or 1 do r[#r + 1] = entry(g.items[i], live[g.items[i].id]) end
  return y.column(r)
end

center = U.corner("notifications", { on_close = function() panel.open = false end, build = function()
  panel.open = true
  st.open, st.now = {}, os.time()
  y.every(30, function() st.now = os.time() end)
  local total = function() return #nt.popups + #nt.history end
  return U.card { width = WIDTH, padding = 14, gap = 12,
    U.header("Notifications", function()
        local n = total()
        return nt.dnd and "Do not disturb is on" or n == 0 and "Nothing new" or n .. (n == 1 and " notification" or " notifications")
      end, false,
      U.round(function() return nt.dnd and "bell-off" or "bell" end, function() nt.dnd = not nt.dnd end, "Do not disturb", function() return nt.dnd end),
      U.round("clear-all", function() nt:clear() end, "Clear all")),
    y.scroll { max_height = 460, gap = 8, children = function()
      local r = {}
      for i, g in ipairs(groups()) do r[i] = card(g) end
      if #r == 0 then
        r[1] = U.empty(nt.dnd and "bell-off" or "bell-empty", "You're all caught up", nil, 190)
      end
      return r
    end } }
end })
return center
