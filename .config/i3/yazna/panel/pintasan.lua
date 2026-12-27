-- panel/pintasan.lua — kotak untuk menambah dan mengubah satu pintasan, dan tab Shortcuts di Settings.
local y = yazna
local T, U, K = require "tema", require "ui", require "pintasan"
local M = {}
local rev = y.state { n = 0 }
y.watch(K.FILE, function() rev.n = rev.n + 1 end)              -- juga kalau config diedit dari luar

-- tombol yang sudah dipegang Yazna (osd.lua)
local MEDIA = { XF86AudioRaiseVolume = 1, XF86AudioLowerVolume = 1, XF86AudioMute = 1, XF86MonBrightnessUp = 1, XF86MonBrightnessDown = 1, XF86AudioPlay = 1, XF86AudioNext = 1, XF86AudioPrev = 1 }
-- dengan Shift ditahan, yang terbaca karakter atasnya; i3 meminta nama tombolnya
local BASE = { exclam = "1", at = "2", numbersign = "3", dollar = "4", percent = "5", asciicircum = "6", ampersand = "7", asterisk = "8", parenleft = "9", parenright = "0", underscore = "minus", plus = "equal",
  colon = "semicolon", quotedbl = "apostrophe", less = "comma", greater = "period", question = "slash", bar = "backslash", asciitilde = "grave", braceleft = "bracketleft", braceright = "bracketright", ISO_Left_Tab = "Tab" }

local function missing(cmd)               -- true kalau programnya jelas tidak ada di PATH
  local b = cmd:match("^%s*(%S+)") or ""
  if not b:match("^[%w_][%w_.+%-]*$") then return false end
  for d in ((os.getenv("PATH") or "/usr/bin") .. ":" .. os.getenv("HOME") .. "/.local/bin"):gmatch("[^:]+") do
    local f = io.open(d .. "/" .. b)
    if f then f:close(); return false end
  end
  return not ({ cd = 1, exec = 1, test = 1, export = 1, ["if"] = 1, ["for"] = 1, ["while"] = 1 })[b]
end

---------------------------------------------------------------- kotak ubah
-- act: perintah i3 yang dipilih, "" bila yang dipakai perintah shell di cmd
local e = y.state { item = false, key = "", mods = {}, cmd = "", act = "", list = {}, listen = false, error = "" }
local editor, field
local function alone(k) return k:match("^F%d+$") or k:match("^XF86") or k == "Print" or k == "Pause" or k == "Menu" or k == "Scroll_Lock" end
local function action(cmd) for _, a in ipairs(K.ACTIONS) do if a[2] == cmd then return a[1] end end end
local function runs() return not e.item or e.item.cmd ~= nil end       -- yang isinya bisa diganti
-- keterangan, dan true bila hanya petunjuk (belum lengkap)
local function problem()
  local k, m = e.key, e.mods
  if k == "" then return editor.capture and "Click Set key, then press the whole combination" or "Choose Super, Ctrl or Alt, click Set key, then press a key", true end
  if k:match("^Cyrillic") or k:match("^U%x%x%x%x") then return "Switch to the English layout, then set the key again" end
  if not (m.W or m.C or m.A) and not alone(k) then return "Add Super, Ctrl or Alt", true end
  if MEDIA[k] and not next(m) then return "This key already controls volume, brightness or media" end
  local spec, release = K.join(m, k), e.item and e.item.release or e.cmd:find("scrot%s+%-s") ~= nil
  for _, b in ipairs(K.list()) do
    if K.same(b.spec, spec) and not (e.item and b.from == e.item.from) then return "Already used by " .. b.name .. (b.release ~= release and " (both would run)" or "") end
  end
  if runs() and e.act == "" and e.cmd:match("^%s*$") then return "Choose an app or type a command", true end
end
local function find(q)
  local r, l = {}, q:lower()
  if l ~= "" then
    for _, o in ipairs(K.OWN) do if #r < 4 and o[1]:lower():find(l, 1, true) then r[#r + 1] = { o[1], o[2], o[3], true } end end
    for _, a in ipairs(K.ACTIONS) do if #r < 4 and a[1]:lower():find(l, 1, true) then r[#r + 1] = { a[1], a[2], "bar", true, true } end end
    for _, a in ipairs(y.search(q)) do if #r < 4 then r[#r + 1] = { a.name, K.command(a), a.icon } end end
  elseif runs() then                      -- belum mengetik: aplikasi yang paling sering dibuka
    for _, a in ipairs(y.search("")) do if #r < 4 then r[#r + 1] = { a.name, K.command(a), a.icon } end end
  end
  e.list = r
end
local function finish(err)
  if err then e.error = err else rev.n = rev.n + 1; editor:close() end
end
local function submit()
  if y.untracked(problem) then return end
  e.error = ""
  local act
  if runs() then
    if e.act ~= "" then act = { i3 = e.act }
    elseif not e.item or e.cmd ~= e.item.cmd then act = { cmd = e.cmd:gsub("^%s+", ""):gsub("%s+$", "") .. "" } end
  end
  K.set(e.item or nil, e.mods, e.key, act, finish)
end
local function button(text, main, fn, on)
  return y.row { height = 36, radius = 18, padding = { 0, 20 }, justify = "center", transition = 120, on_click = fn, opacity = function() return (not on or on()) and 1 or 0.45 end,
    bg = main and U.active or U.tile, hover = { bg = main and y.mix(U.active, U.base, 0.12) or U.tile_hover }, U.text(text, 12, { weight = "bold", fg = main and U.on_active or T.on_surface }) }
end
local function picture(icon, own, size) return own and U.icon(icon, size - 4) or U.app_icon(icon, size) end

-- menunggu tombol. Mulai Yazna 0.4.12 kombinasinya bisa langsung ditekan; versi lama: pilih Super di sini, lalu tekan tombolnya
local function listen(on)
  e.listen = on
  if editor.capture then editor:capture(on) end
end

editor = y.popup { anchor = "center", on_close = function() e.listen = false end,
  on_key = function(ev)
    if not e.listen then return end
    local k = ev.key
    if k == "Escape" then listen(false); return true end
    if k:match("^Shift") or k:match("^Control") or k:match("^Super") or k:match("^Alt") or k:match("^Meta") or k:match("^ISO_Level") or k:match("^ISO_Next") or k == "Caps_Lock" or k == "Num_Lock" then return true end
    local m = {}
    if not editor.capture or not (ev.super or ev.ctrl or ev.alt or ev.shift) then for i in pairs(e.mods) do m[i] = true end end
    if ev.super then m.W = true end
    if ev.ctrl then m.C = true end
    if ev.alt then m.A = true end
    if ev.shift then m.S = true end
    e.mods, e.key = m, BASE[k] or #k == 1 and k:lower() or k
    listen(false)
    return true
  end,
  build = function()
    local item = e.item
    local mods = { gap = 6 }
    for i, m in ipairs(K.MODS) do
      mods[i] = U.button(m[2], function()
        local n = {}
        for k in pairs(e.mods) do n[k] = true end
        n[m[1]] = not n[m[1]] and true or nil
        e.mods = n
      end, { on = function() return e.mods[m[1]] end, height = 36 })
    end
    mods[#mods + 1] = y.row { grow = 1, height = 36, radius = 18, justify = "center", border_width = 1.5, bg = U.tile, hover = { bg = U.tile_hover }, transition = 120,
      border = function() return e.listen and T.primary or U.clear end, on_click = function() listen(not e.listen) end,
      U.text(function()
        if e.listen then return editor.capture and "Press the keys…" or "Press a key…" end
        if e.key == "" then return "Set key" end
        local c = K.caps(e.key)
        return c[#c]
      end, 12, { weight = "bold" }) }
    local box = { width = 480, padding = 20, gap = 14,
      y.column { gap = 3, U.text(item and "Edit shortcut" or "New shortcut", 17, { weight = "bold" }), U.note(item and not item.cmd and item.name or "Choose the keys, then what they do", 11, { max_width = 440 }) },
      y.row(mods) }
    if runs() then
      field = y.input { grow = 1, size = 13, text = e.act ~= "" and action(e.act) or e.cmd, placeholder = "Search an app or an action, or type a command", fg = T.on_surface, placeholder_fg = U.muted,
        on_click = function() listen(false) end, on_change = function(t) if e.act == "" or t ~= action(e.act) then e.act, e.cmd = "", t; find(t) end end, on_submit = submit }
      box[#box + 1] = y.row { height = 42, radius = 21, padding = { 0, 16 }, gap = 11, clip = true, bg = U.tile, U.icon("search", 16, U.muted), field }
      box[#box + 1] = y.column { gap = 4, height = 4 * 42 + 12, children = function()
        local r = {}
        for i, a in ipairs(e.list) do
          r[i] = y.row { height = 42, radius = U.ROW, padding = { 0, 14 }, gap = 12, transition = 120, bg = U.clear, hover = { bg = U.tile },
            on_click = function()
              if a[5] then e.act, e.cmd = a[2], ""; field:set_text(a[1]) else field:set_text(a[2]) end
              e.list = {}
            end,
            y.row { width = 24, justify = "center", picture(a[3], a[4], 24) }, U.text(a[1], 12, { max_width = 200 }), U.note(a[2], 11, { grow = 1 }) }
        end
        if #r == 0 and (e.act ~= "" or e.cmd ~= "") then
          local name, icon, own = action(e.act), "bar", true
          if e.act == "" then name, icon, own = K.who(e.cmd) end
          local gone = e.act == "" and missing(e.cmd)
          r[1] = y.row { height = 42, radius = U.ROW, padding = { 0, 14 }, gap = 12, bg = U.soft, y.row { width = 24, justify = "center", picture(icon, own, 24) },
            U.text(icon == "cat-other" and "Custom command" or name, 12, { weight = "bold", grow = 1 }), gone and U.text("Not installed", 11, { fg = T.error }) or U.icon("check", 16, T.primary) }
        end
        return r
      end }
    end
    box[#box + 1] = U.text(function() return e.error ~= "" and e.error or problem() or " " end, 11, { width = 440, wrap = true,
      fg = function() local text, hint = problem(); return (e.error ~= "" or text and not hint) and T.error or U.muted end })
    box[#box + 1] = y.row { gap = 8, item and button("Remove", false, function() K.remove(item, finish) end) or false, y.box { grow = 1 },
      button("Cancel", false, function() editor:close() end), button("Save", true, submit, function() return not problem() end) }
    return U.card(box)
  end }
function M.edit(item)
  local mods, key = {}, ""
  if item then mods, key = K.split(item.spec) end
  e.item, e.mods, e.key, e.cmd, e.act, e.list, e.error, e.listen = item or false, mods, key, item and item.cmd or "", "", {}, "", false
  if not item then find("") end
  editor:open()
end
function M.changed() return rev.n end

---------------------------------------------------------------- tab Shortcuts
function M.page(width)
  local help = require "panel.bantuan"
  return y.column { gap = 14,
    y.row { height = 40, gap = 8, y.column { grow = 1, gap = 3, U.text("Click a shortcut to change it", 13, { weight = "bold" }), U.note("Saved to ~/.config/i3/config, the last version stays in config.bak", 11) },
      U.button("Open file", function() y.exec("alacritty -e ${EDITOR:-nvim} ~/.config/i3/config") end, { icon = "edit", height = 36 }),
      button("Add shortcut", true, function() M.edit() end) },
    y.column { children = function() local _ = rev.n; return { help.groups("", width > 560 and 2 or 1) } end } }
end
return M
