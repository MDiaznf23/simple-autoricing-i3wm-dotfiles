-- pintasan.lua — membaca dan mengubah bindsym di config i3. Dipakai Super+Shift+h dan Settings > Shortcuts.
-- Pintasan tetap tinggal di ~/.config/i3/config. Hanya baris yang bersangkutan yang ditulis ulang, hasilnya diperiksa
-- dulu dengan `i3 -C`, dan isi sebelumnya selalu disalin ke config.bak.
local y = yazna
local K = { FILE = os.getenv("HOME") .. "/.config/i3/config", GROUPS = { "Apps", "Desktop", "Windows", "Workspaces", "i3" } }
K.MODS = { { "W", "Super", "Mod4" }, { "C", "Ctrl", "Ctrl" }, { "A", "Alt", "Mod1" }, { "S", "Shift", "Shift" } }
local ALIAS = { mod4 = "W", ctrl = "C", control = "C", mod1 = "A", shift = "S" }
local LABEL = { Return = "Enter", Escape = "Esc", Left = "←", Right = "→", Up = "↑", Down = "↓", Prior = "Page Up", Next = "Page Down", BackSpace = "Backspace", space = "Space",
  semicolon = ";", comma = ",", period = ".", slash = "/", minus = "-", equal = "=", apostrophe = "'", grave = "`", backslash = "\\", bracketleft = "[", bracketright = "]" }
-- milik desktop ini: { nama, perintah, ikon }. K.OWN dijalankan, K.ACTIONS perintah i3.
K.OWN = {
  { "Launcher", "yazna msg launcher", "search" }, { "Start menu", "yazna msg menu", "cat-all" }, { "Dashboard", "yazna msg dashboard", "dashboard" }, { "Controls", "yazna msg control", "tune" },
  { "Media player", "yazna msg media", "music" }, { "Wallpaper picker", "yazna msg wallpaper", "wallpaper" }, { "Settings", "yazna msg settings", "gear" }, { "Power menu", "yazna msg power", "power" },
  { "Keyboard shortcuts", "yazna msg help", "keyboard" }, { "Do not disturb", "yazna msg dnd", "bell-off" }, { "Lock screen", "lock", "lock" },
  { "Screenshot", "scrot ~/Pictures/Screenshots/screenshot_%Y%m%d_%H%M%S.png", "monitor" }, { "Screenshot an area", "scrot -s ~/Pictures/Screenshots/screenshot_%Y%m%d_%H%M%S.png", "monitor" },
  { "Copy an area", "scrot -s -o /tmp/screenshot.png && xclip -selection clipboard -t image/png -i /tmp/screenshot.png", "monitor" },
  { "Next workspace", "yazna msg workspace next", "arrow-down", "Workspaces" }, { "Previous workspace", "yazna msg workspace prev", "arrow-up", "Workspaces" } }
K.ACTIONS = { { "Close window", "kill" }, { "Fullscreen", "fullscreen toggle" }, { "Float or tile window", "floating toggle" }, { "Keep window on every workspace", "sticky toggle" },
  { "Last used workspace", "workspace back_and_forth" }, { "Hide window", "move scratchpad" }, { "Show hidden window", "scratchpad show" },
  { "Stacked layout", "layout stacking" }, { "Tabbed layout", "layout tabbed" }, { "Split layout", "layout toggle split" }, { "Split sideways", "split h" }, { "Split downwards", "split v" },
  { "Focus the parent", "focus parent" }, { "Reload i3", "reload" }, { "Restart i3", "restart" } }

---------------------------------------------------------------- tombol
-- "Mod4+Shift+f" -> { W = true, S = true }, "f". nil kalau memakai modifier lain.
function K.split(spec)
  local mods, key = {}, nil
  for part in spec:gmatch("[^+%s]+") do
    if key then return end
    if ALIAS[part:lower()] then mods[ALIAS[part:lower()]] = true else key = part end
  end
  return key and mods, key
end
local function join(mods, key, name)      -- name: "$mod" bila config memakainya untuk tombol itu
  local r = {}
  for _, m in ipairs(K.MODS) do if mods[m[1]] then r[#r + 1] = name and name[m[3]] or m[3] end end
  r[#r + 1] = key
  return table.concat(r, "+")
end
function K.join(mods, key) return join(mods, key) end
function K.caps(spec)                     -- tulisan tiap tombol: { "Super", "Shift", "F" }
  local mods, key = K.split(spec)
  if not mods then return { spec } end
  local r = {}
  for _, m in ipairs(K.MODS) do if mods[m[1]] then r[#r + 1] = m[2] end end
  r[#r + 1] = LABEL[key] or #key == 1 and key:upper() or key:gsub("^XF86", "")
  return r
end
function K.same(a, b)
  local ma, ka = K.split(a)
  local mb, kb = K.split(b)
  return ma and mb and join(ma, ka):lower() == join(mb, kb):lower() or a == b
end

---------------------------------------------------------------- perintah
-- i3 membuka \" dua kali: saat membaca config, lalu saat menjalankan perintahnya (di situ \\ juga).
-- exec di config i3 -> perintah shell. nil kalau bukan satu exec saja (misalnya dirangkai dengan ; atau ,)
local function unexec(what)
  local run = what:match("^exec%s+(.*)$")
  if not run then return end
  local quiet
  run, quiet = run:gsub("^%-%-no%-startup%-id%s+", "")
  run = run:gsub('\\"', '"')
  if run:sub(1, 1) == '"' then
    local i = 2
    while i <= #run and run:sub(i, i) ~= '"' do i = i + (run:sub(i, i) == "\\" and 2 or 1) end
    if i ~= #run then return end
    run = run:sub(2, -2)
  elseif run:find("[;,]") then return end
  return run:gsub('\\(["\\])', "%1") .. "", quiet > 0
end
-- i3 memotong perintah di ; dan , kecuali di dalam tanda kutip
local function toexec(cmd, quiet)
  if cmd:find('[;,\\]') or cmd:sub(1, 1) == '"' then cmd = ('"' .. cmd:gsub('["\\]', "\\%0") .. '"'):gsub('\\"', '\\\\"') end
  return "exec " .. (quiet and "--no-startup-id " or "") .. cmd
end
local function first(s) return s:sub(1, 1):upper() .. s:sub(2) end
function K.command(app)                   -- Exec di file .desktop -> perintah biasa
  local c = app.exec:gsub("%%%%", "\1"):gsub("%s*%%%a", ""):gsub("\1", "%%")
  return app.terminal and "alacritty -e " .. c or c
end
local function binary(cmd) return (cmd:match("^%s*(%S+)") or ""):match("[^/]*$") end
-- perintah shell -> nama, ikon, ikon itu milik kita?, kelompok
function K.who(cmd)
  for _, o in ipairs(K.OWN) do if o[2] == cmd then return o[1], o[3], true, o[4] or "Desktop" end end
  local simple
  for _, a in ipairs(y.apps()) do
    local c = K.command(a)
    if c == cmd then return a.name, a.icon, false, "Apps" end
    if not simple and not a.terminal and cmd == binary(cmd) and binary(c):lower() == cmd:lower() then simple = a end
  end
  if simple then return simple.name, simple.icon, false, "Apps" end
  return cmd:find("%s") and cmd or first(binary(cmd)), "cat-other", true, "Apps"
end
local function describe(what)             -- perintah i3 -> kelompok, keterangan
  for _, a in ipairs(K.ACTIONS) do if a[2] == what then return (what == "reload" or what == "restart") and "i3" or what:find("^workspace") and "Workspaces" or "Windows", a[1] end end
  local ws = what:match("^move container to workspace%s+(.*)$")
  if ws then return "Workspaces", "Move window to " .. ws end
  ws = what:match("^workspace%s+(.*)$")
  if ws then return "Workspaces", "Go to " .. ws end
  local mode = what:match('^mode%s+"?([^";]*)')
  if mode then return "i3", first(mode) .. " mode" end
  if what:find("^exec") then return "Apps", what:gsub("^exec%s+", ""):gsub("^%-%-no%-startup%-id%s+", "") .. "" end
  return "Windows", first((what:gsub(",.*", "")))
end

---------------------------------------------------------------- membaca
local function load() local f = io.open(K.FILE, "rb"); if not f then return "" end; local s = f:read("*a"); f:close(); return s end
local function parse(text)
  local vars, all = {}, {}
  for k, v in ("\n" .. text):gmatch("\n%s*set%s+(%$%S+)%s+([^\n]*)") do vars[k] = v:gsub("%s+$", ""):gsub('^"(.*)"$', "%1") end
  local function expand(x) return (x:gsub("%$[%w_]+", vars)) end
  local short = {}                        -- Mod4 -> $mod
  for k, v in pairs(vars) do if (v == "Mod4" or v == "Mod1") and (not short[v] or k < short[v]) then short[v] = k end end
  local depth, at = 0, 1
  for l in (text:sub(-1) == "\n" and text or text .. "\n"):gmatch("([^\n]*)\n") do
    if not l:match("^%s*#") then
      local flags, rest = "", depth == 0 and l:match("^%s*bindsym%s+(.*)$")      -- yang di dalam mode { } dilewati
      while rest and rest:match("^%-%-") do
        local f, r = rest:match("^(%S+%s+)(.*)$")
        if not f then break end
        flags, rest = flags .. f, r
      end
      local key, what = (rest or ""):match("^(%S+)%s+(.-)%s*$")
      if key then
        local spec, full = expand(key), expand(what)
        local cmd, quiet = unexec(what)
        local group, name
        if cmd then local _; name, _, _, group = K.who(expand(cmd)) else group, name = describe(full) end
        all[#all + 1] = { spec = spec, keys = K.caps(spec), name = name, group = group, cmd = cmd, quiet = quiet, what = what, flags = flags,
          release = flags:find("%-%-release") ~= nil, from = at, raw = l, fixed = not K.split(spec) or l:sub(-1) == "\\" }
      end
      if l:match("{%s*$") then depth = depth + 1 elseif l:match("^%s*}") then depth = math.max(0, depth - 1) end
    end
    at = at + #l + 1
  end
  return all, short
end
function K.list() return (parse(load())) end

---------------------------------------------------------------- menulis
local BUSY = false
local function save(old, new, done)
  if BUSY then return done("Still saving, try again") end
  local try = K.FILE .. ".new"
  local f, err = io.open(try, "wb")
  if not f then return done(err) end
  f:write(new); f:close()
  BUSY = true
  -- ditolak hanya kalau kesalahannya bertambah: config yang dari awal sudah punya peringatan tetap bisa diubah
  local q = function(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
  y.spawn(([[F=%s; N=%s
a=$(i3 -C -c "$F" 2>&1 | grep -c ERROR); b=$(i3 -C -c "$N" 2>&1); [ "$(printf '%%s\n' "$b" | grep -c ERROR)" -le "$a" ] || { printf '%%s\n' "$b" | grep -m1 ERROR; rm -f "$N"; exit 1; }]]):format(q(K.FILE), q(try)),
    function(out, code)
      BUSY = false
      if code ~= 0 then return done("i3 refused it: " .. ((out or ""):match("ERROR:%s*([^\n]*)") or "unknown error")) end
      os.remove(try)
      if load() ~= old then return done("The config changed meanwhile, try again") end
      local b = io.open(K.FILE .. ".bak", "wb")
      if b then b:write(old); b:close() end
      local w, e = io.open(K.FILE, "wb")          -- ditulis di tempat, jadi symlink tetap symlink
      if not w then return done(e) end
      w:write(new); w:close()
      y.exec("i3-msg reload >/dev/null 2>&1")
      done()
    end)
end
local function still(text, item) return text:sub(item.from, item.from + #item.raw - 1) == item.raw end
local MARK = "# Added from Settings"

-- item = nil: pintasan baru. act = { cmd = perintah shell } atau { i3 = perintah i3 }, nil: hanya tombolnya yang diganti.
-- done(err) dipanggil setelah selesai; err kosong = berhasil
function K.set(item, mods, key, act, done)
  local text = load()
  local _, short = parse(text)
  local what = act and (act.i3 or toexec(act.cmd, not item or item.quiet or not item.cmd))
  local flags = item and item.flags or ""
  if act then                              -- scrot -s baru bisa memilih area setelah tombolnya dilepas
    local area = act.cmd and act.cmd:find("scrot%s+%-s")
    if area and not flags:find("--release", 1, true) then flags = "--release " .. flags end
  end
  local line = "bindsym " .. flags .. join(mods, key, short) .. " " .. (what or item.what)
  if item then
    if not still(text, item) then return done("The config changed meanwhile, try again") end
    return save(text, text:sub(1, item.from - 1) .. item.raw:match("^%s*") .. line .. text:sub(item.from + #item.raw), done)
  end
  if text:sub(-1) ~= "\n" then text = text .. "\n" end
  local _, e = text:find(MARK .. "\n", 1, true)
  local new = e and text:sub(1, e) .. line .. "\n" .. text:sub(e + 1) or text .. "\n" .. MARK .. "\n" .. line .. "\n"
  save(load(), new, done)
end
function K.remove(item, done)
  local text = load()
  if not still(text, item) then return done("The config changed meanwhile, try again") end
  save(text, text:sub(1, item.from - 1) .. text:sub(item.from + #item.raw + 1), done)
end
return K
