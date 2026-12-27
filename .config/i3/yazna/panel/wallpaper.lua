-- wallpaper.lua — pilih wallpaper, lalu semua warna ikut berganti (Super+Shift+b).   yazna msg wallpaper
local y = yazna
local T, U, S = require "tema", require "ui", require "pengaturan"
local COLS, W, H = 4, 208, 134
local CACHE = os.getenv("HOME") .. "/.cache/yazna/thumbs/"
local s = y.state { list = {}, sel = 1, ready = {} }
local cards, pop, making = {}, nil, false

local function thumb(name) return CACHE .. name .. ".jpg" end
-- Gambar kecil dibuat sekali, satu per satu di latar belakang, dan muncul begitu jadi.
local function make(list)
  if making then return end
  making = true
  y.run(function()
    y.spawn("mkdir -p " .. U.q(CACHE))
    for _, n in ipairs(list) do
      local src, dst = S.wallpaper .. "/" .. n, thumb(n)
      y.spawn(("[ %s -nt %s ] || { command -v magick >/dev/null && M=magick || M=convert; nice $M %s'[0]' -thumbnail %dx%d^ -gravity center -extent %dx%d -quality 85 %s; }")
        :format(U.q(dst), U.q(src), U.q(src), W, H, W, H, U.q(dst)))
      local r = {}
      for k in pairs(s.ready) do r[k] = true end
      r[n] = true
      s.ready = r
    end
    making = false
  end)
end

local function apply(i)
  local n = s.list[i]
  pop:close()
  if n then y.exec(T.engine .. " " .. U.q(S.wallpaper .. "/" .. n)) end
end

pop = y.popup { anchor = "center",
  on_key = function(e)
    local d = ({ Right = 1, Left = -1, Down = COLS, Up = -COLS, Tab = 1 })[e.key]
    if d and #s.list > 0 then
      s.sel = math.max(1, math.min(#s.list, s.sel + d))
      if cards[s.sel] then cards[s.sel]:reveal() end
      return true
    end
    if e.key == "Return" then apply(s.sel); return true end
  end,
  build = function()
    local list = {}
    local files = y.files(S.wallpaper) or {}
    for _, n in ipairs(files) do if n:lower():match("%.jpe?g$") or n:lower():match("%.png$") then list[#list + 1] = n end end
    table.sort(list)
    local now = 1                         -- mulai dari wallpaper yang sedang dipakai, dan gulir ke sana
    for i, n in ipairs(list) do if T.wallpaper and T.wallpaper:match("[^/]*$") == n then now = i end end
    s.list, s.sel, cards = list, now, {}
    -- pointer yang kebetulan sudah ada di atas sebuah kartu saat dibuka tidak boleh memindahkan pilihan
    local moved = false
    y.after(0.05, function() if cards[now] then cards[now]:reveal() end end)
    y.after(0.35, function() moved = true end)
    make(list)
    local g = { columns = COLS, gap = 10 }
    for i, n in ipairs(list) do
      local now = T.wallpaper and T.wallpaper:match("[^/]*$") == n
      g[i] = y.stack { width = W, height = H, radius = U.CARD, clip = true, bg = U.tile, ref = function(c) cards[i] = c end,
        on_enter = function() if moved then s.sel = i end end, on_motion = function() if moved then s.sel = i end end, on_click = function() apply(i) end,
        y.image { width = W, height = H, fit = "cover", radius = U.CARD, src = function() return s.ready[n] and thumb(n) or nil end },
        y.box { place = "fill", radius = U.CARD, border_width = 3, transition = 120, border = function() return s.sel == i and T.primary or U.clear end },
        now and y.row { place = "top-right", padding = 10, y.row { width = 24, height = 24, radius = 12, justify = "center", bg = U.active, U.icon("check", 14, U.on_active) } } or false }
    end
    return U.card { padding = 16, gap = 14,
      U.header("Wallpaper", function() return s.list[s.sel] or "Colors follow the image you pick" end, false,
        U.round("palette", function() pop:close(); require("panel.setelan").open("Appearance") end, "Color settings"),
        U.round("folder", function() pop:close(); y.exec("xdg-open " .. U.q(S.wallpaper)) end, "Open folder")),
      #list > 0 and y.scroll { max_height = 430, y.grid(g) } or U.empty("wallpaper", "No images yet", "Put some in " .. S.wallpaper) }
  end }
y.on("wallpaper", function() pop:toggle() end)
return pop
