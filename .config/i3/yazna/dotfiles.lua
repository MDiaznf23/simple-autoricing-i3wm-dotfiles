-- dotfiles.lua — isi ~/.config/i3/config-dotfiles, file KUNCI=nilai yang sama seperti dulu.
-- D.MAX_WORKSPACES, D.ICON_THEME, D.DOCK_ENABLED, D.MAX_DOCK_APPS bersifat reaktif; D.set(kunci, nilai) menulis ke file.
local y = yazna
local FILE = os.getenv("HOME") .. "/.config/i3/config-dotfiles"
local s = y.state { MAX_WORKSPACES = 5, ICON_THEME = "Tela", DOCK_ENABLED = true, MAX_DOCK_APPS = 12 }

local function load()
  local text = "\n" .. (y.read(FILE) or "")
  local function get(k) return text:match("\n" .. k .. "=([^\n]*)") end
  s.MAX_WORKSPACES = math.max(1, math.min(10, tonumber(get "MAX_WORKSPACES") or 5))
  s.MAX_DOCK_APPS = math.max(1, tonumber(get "MAX_DOCK_APPS") or 12)
  s.DOCK_ENABLED = get "DOCK_ENABLED" ~= "false"
  local icons = get "ICON_THEME"
  if icons and icons ~= "" and icons ~= s.ICON_THEME then
    local first = not s.loaded
    s.ICON_THEME = icons
    if not first then y.reload() end           -- tema ikon dibaca saat Yazna mulai
  end
  s.loaded = true
end
load()
y.watch(FILE, load)

local D = setmetatable({}, { __index = s })
function D.set(key, value)
  local text = "\n" .. (y.read(FILE) or "")
  local line = key .. "=" .. tostring(value)
  local a, b = text:find("\n" .. key .. "=[^\n]*")
  text = a and text:sub(1, a) .. line .. text:sub(b + 1) or text:gsub("\n*$", "\n") .. line .. "\n"
  local f = io.open(FILE .. ".tmp", "w")
  if not f then return end
  f:write(text:sub(2)); f:close()
  os.rename(FILE .. ".tmp", FILE)
end
return D
