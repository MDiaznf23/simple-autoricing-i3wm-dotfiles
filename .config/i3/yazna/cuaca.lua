-- cuaca.lua — data cuaca dari open-meteo, dipakai bar dan dashboard.
local y = yazna
local U, S = require "ui", require "pengaturan"

-- data terakhir disimpan, jadi langsung tampil walau sedang offline
local c = y.persist("cuaca-i3", { at = 0, temp = false, code = 3, days = {}, feels = false, humidity = false, wind = false, rain = false, sunrise = false, sunset = false })
local DESC = { [0] = "Clear", "Mainly Clear", "Partly Cloudy", "Overcast", [45] = "Foggy", [48] = "Foggy", [51] = "Light Drizzle", [53] = "Drizzle",
  [55] = "Dense Drizzle", [56] = "Freezing Drizzle", [57] = "Freezing Drizzle", [61] = "Slight Rain", [63] = "Moderate Rain", [65] = "Heavy Rain",
  [66] = "Freezing Rain", [67] = "Freezing Rain", [71] = "Slight Snow", [73] = "Snow", [75] = "Heavy Snow", [77] = "Snow Grains",
  [80] = "Slight Showers", [81] = "Showers", [82] = "Violent Showers", [85] = "Snow Showers", [86] = "Snow Showers", [95] = "Thunderstorm",
  [96] = "Thunderstorm", [99] = "Thunderstorm" }
local function icon(k)
  return k >= 95 and "weather-storm" or (k >= 71 and k <= 77 or k >= 85) and "weather-snow" or k >= 51 and "weather-rain" or k >= 45 and "weather-fog" or k == 0 and "weather-sunny" or k <= 2 and "weather-partly" or "weather-cloudy"
end
local URL = ("https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code"
  .. "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset&forecast_days=5&timezone=auto"):format(S.lat, S.lon)
local place = S.lat .. "," .. S.lon .. " 2"          -- angka: naikkan kalau data yang diminta berubah, supaya simpanan lama tidak dipakai
local function fetch()
  if os.time() - c.at < 1700 and c.place == place then return end
  y.spawn("curl -sf -m 15 " .. U.q(URL), function(out)
    local d = y.json.decode(out)
    if not d or not d.current or not d.daily then return end      -- offline: pakai yang lama
    local days = {}
    for i, date in ipairs(d.daily.time) do
      local Y, M, D = date:match("(%d+)-(%d+)-(%d+)")
      days[i] = { name = os.date("%a", os.time { year = Y, month = M, day = D, hour = 12 }), code = d.daily.weather_code[i] or 3,
        max = d.daily.temperature_2m_max[i] or 0, min = d.daily.temperature_2m_min[i] or 0 }
    end
    local now, day = d.current, d.daily
    local function clock(t) return type(t) == "table" and type(t[1]) == "string" and t[1]:match("T(%d+:%d+)") or false end
    c.feels, c.humidity, c.wind = now.apparent_temperature or false, now.relative_humidity_2m or false, now.wind_speed_10m or false
    c.rain, c.sunrise, c.sunset = day.precipitation_probability_max and day.precipitation_probability_max[1] or false, clock(day.sunrise), clock(day.sunset)
    c.temp, c.code, c.days, c.place, c.at = d.current.temperature_2m, d.current.weather_code, days, place, os.time()
  end)
end
y.every(1800, fetch)


return { data = c, icon = icon, now = function() return icon(c.code) end,
  desc = function(k) return DESC[k or c.code] or "?" end, ready = function() return c.temp and true or false end, fetch = fetch }
