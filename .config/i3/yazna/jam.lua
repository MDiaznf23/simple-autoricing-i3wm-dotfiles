-- jam.lua — format jam di bar. Diatur dari Settings > Bar; kartu jam di dashboard dan layar kunci ikut 12 atau 24 jamnya.
local y = yazna
local T, U, L = require "tema", require "ui", require "pilihan"
local J = {}
J.DATES = { { "none", "Off" }, { "short", "Short" }, { "long", "Long" }, { "number", "Numbers" }, { "custom", "Custom" } }
local DATE = { short = "%a %d %b", long = "%A, %d %B", number = "%d/%m/%Y" }

function J.time(plain)                    -- plain: tanpa detik dan AM/PM, untuk jam besar
  local sec = L.clock_seconds and not plain and ":%S" or ""
  return L.clock_12h and "%-I:%M" .. sec .. (plain and "" or " %p") or "%H:%M" .. sec
end
-- gaya Classic aslinya tanpa tanggal; gaya lain memakai yang pendek
function J.date_style(classic) return L.clock_date or (classic and "none" or "short") end
function J.date(classic)
  local s = J.date_style(classic)
  if s == "custom" then return (L.clock_custom:gsub("^[!*]+", "")) end       -- ! dan * punya arti lain di os.date
  return DATE[s] or ""
end

local function mark(kind)                 -- batas antara jam dan tanggal
  if kind == "line" then return y.box { width = 1, height = 14, bg = y.alpha(T.on_surface, 0.32) } end
  if kind == "dot" then return y.box { width = 4, height = 4, radius = 2, bg = T.primary } end
end
-- isi modul jam: jam, batas, tanggal
function J.view(size, small, classic)
  local time = U.text(y.clock(J.time()), size, { weight = "bold" })
  local fmt = J.date(classic)
  if fmt == "" then return y.row { time } end
  local date = U.text(y.clock(fmt), small, { weight = "medium", fg = U.muted })
  local m = mark(L.clock_mark)
  local r = { gap = m and 10 or 8 }
  if L.clock_date_first then r[1], r[2], r[3] = date, m or time, m and time or nil else r[1], r[2], r[3] = time, m or date, m and date or nil end
  return y.row(r)
end
return J
