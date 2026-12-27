-- panel/pembaruan.lua — tab Updates di Settings, dan pemeriksaan sehari sekali. Kerjanya ada di ~/.config/i3/update.sh.
local y = yazna
local T, U, L = require "tema", require "ui", require "pilihan"
local HOME = os.getenv("HOME")
local SCRIPT, STATUS = HOME .. "/.config/i3/update.sh", HOME .. "/.local/state/i3-dotfiles/status"
local s = y.state { rev = 0 }
local keep = y.persist("updates-i3", { told = "" })       -- pembaruan yang sudah diberitahukan
local M = { recolor = function() end }                    -- diisi setelan.lua: warnai ulang kalau template-nya berubah

-- isi berkas status: { state = "available", version = ..., change = { ... } }
local function status()
  local r = { change = {}, kept = {}, replaced = {} }
  for k, v in (y.read(STATUS) or ""):gmatch("(%a+) ([^\n]*)") do if type(r[k]) == "table" then table.insert(r[k], v) else r[k] = v end end
  r.time = tonumber(r.time) or 0
  if (r.state == "checking" or r.state == "updating") and os.time() - r.time > 660 then r.state, r.message = "error", "The last update did not finish. Try again." end
  return r
end
local function busy(now) return now.state == "checking" or now.state == "updating" end
-- dilepas dari Yazna (y.exec): Yazna memuat ulang di tengah pembaruan
local function run(what) y.exec(U.q(SCRIPT) .. " " .. what .. " >/dev/null 2>&1") end

-- diberitahukan sekali untuk tiap pembaruan, dan hanya kalau tab-nya sedang tidak dibuka
local function tell(now)
  local id = (now.count or "") .. (now.change[1] or "")
  if keep.told == id then return end
  keep.told = id
  if M.visible and M.visible() then return end
  y.exec(('[ "$(notify-send -a "i3 desktop" -A default=Open "Update available" %s)" = default ] && yazna msg settings Updates'):format(U.q(now.change[1] or "Open Settings > Updates to install it")))
end
y.on("update-status", function()
  s.rev = s.rev + 1
  local now = status()
  if now.state == "done" and now.recolor then M.recolor() end
  if now.state == "available" then tell(now) end
end)
y.every(1800, function() y.untracked(function()
  local now = status()
  if L.updates and not busy(now) and os.time() - now.time > (now.state == "error" and 3600 or 86400) then y.after(20, function() run "check" end) end      -- ditunda: jaringan belum tentu siap saat login
end) end)

local TITLE = { checking = "Checking for updates…", updating = "Updating…", current = "You are up to date", error = "Something went wrong" }
local function card(p) p.radius, p.bg, p.padding, p.gap, p.align = U.CARD, U.plate, 18, p.gap or 10, "stretch"; return y.column(p) end
local function list(width, title, items, note)
  local r = { U.text(title, 13, { weight = "bold" }) }
  for _, t in ipairs(items) do r[#r + 1] = y.row { gap = 10, align = "start", y.row { height = 16, y.box { width = 5, height = 5, radius = 2.5, bg = T.primary } }, U.text(t, 12, { width = width - 52, wrap = true }) } end
  if note then r[#r + 1] = U.note(note, 11, { width = width - 36, wrap = true }) end
  return card(r)
end

function M.page(width)
  local _ = s.rev
  local now = status()
  local st, wait = now.state, busy(now)
  -- dicek sendiri saat tab dibuka, paling sering tiap 10 menit
  if not wait and st ~= "done" and os.time() - now.time > 600 then st, wait = "checking", true; y.after(0.05, function() run "check" end) end
  local n = tonumber(now.count) or #now.change
  local new = st == "available"
  local title = new and (n == 1 and "1 update available" or n > 1 and n .. " updates available" or "Update available")
    or st == "done" and (now.undone and "Went back to the previous version" or "Updated") or TITLE[st] or "Updates"
  local note = st == "error" and now.message or now.version and "Version " .. now.version or st == "checking" and "The first check can take a little longer" or "From GitHub"
  local on = new and U.on_active or T.on_surface
  local act
  if new then
    act = y.row { height = 38, radius = 19, padding = { 0, 22 }, bg = U.on_active, transition = 120, hover = { bg = y.mix(U.on_active, U.active, 0.14) }, U.text("Update", 12, { weight = "bold", fg = U.active }), on_click = function()
      if now.need then y.exec("alacritty -e sh -c " .. U.q(U.q(SCRIPT) .. " install; echo; printf 'Press Enter to close '; read -r _")) else run "apply" end
    end }
  elseif not wait then act = U.button("Check again", function() run "check" end, { height = 38, pad = 18 }) end
  local r = { gap = 14,
    y.row { height = 84, radius = U.CARD, padding = { 0, 22 }, gap = 18, bg = new and U.active or U.plate,
      U.icon(st == "error" and "info" or (st == "current" or st == "done") and "check" or "refresh", 26, st == "error" and T.error or on),
      y.column { grow = 1, gap = 4, U.text(title, 16, { weight = "bold", fg = on }), U.text(note, 11, { fg = new and y.alpha(U.on_active, 0.8) or U.muted }) }, act or false } }
  if new then
    r[#r + 1] = list(width, "What's new", now.change, n > #now.change and "and " .. n - #now.change .. " more" or nil)
    if now.need then r[#r + 1] = list(width, "New packages", { (now.need:gsub("%s+$", "")) }, "A terminal opens to install them first and asks for your password.") end
  elseif st == "done" then
    if now.relogin then r[#r + 1] = card { U.text("Log out and in again to finish.", 12) } end
    if #now.kept > 0 then r[#r + 1] = list(width, "Kept your version", now.kept, "You and the update both changed these files, and they could not be combined.") end
    if #now.replaced > 0 then r[#r + 1] = list(width, "Partly replaced", now.replaced, "You and the update changed the same lines, so the new ones are used. Your copy is in ~/.local/state/i3-dotfiles/last") end
  end
  local function row(name, about, control)
    return y.row { height = 40, gap = 16, y.column { grow = 1, gap = 3, U.text(name, 13, { weight = "bold" }), U.note(about, 11, { max_width = width - 220 }) }, control or false }
  end
  r[#r + 1] = card { gap = 14,
    row("Check every day", "Shows a notification when there is something new", U.switch(function() return L.updates end, function() L.updates = not L.updates end)),
    U.line(),
    row("Your changes stay", "Shortcuts, bar, colors, and files you edited are kept", now.undo and not wait and U.button("Undo last update", function() run "undo" end) or nil) }
  return y.column(r)
end
return M
