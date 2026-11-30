local balance = require("config.balance")

local hot_plasma_icon = "__stellar-energy__/graphics/fluids/hot-plasma.png"
local cold_plasma_icon = "__stellar-energy__/graphics/fluids/cold-plasma.png"
-- Steam icons will be created by user (colorized versions of vanilla steam)
local steam_icon_base = "__stellar-energy__/graphics/icons/steam-"

-- Colors for cold/hot plasma fluids (unchanged from original)
local plasma_colors = {
  [1] = { color = {0.15, 0.85, 1.00}, glow = {0.20, 0.90, 1.00} },
  [2] = { color = {0.25, 0.55, 1.00}, glow = {0.30, 0.65, 1.00} },
  [3] = { color = {0.55, 0.25, 1.00}, glow = {0.65, 0.35, 1.00} },
  [4] = { color = {1.00, 0.25, 0.70}, glow = {1.00, 0.35, 0.80} }
}

-- Steam colors per tier (colorized vanilla steam):
-- MK1: slightly cyan/blueish
-- MK2: slightly more blue
-- MK3: bright blue
-- MK4: blue-purple
local steam_colors = {
  mk1 = { r = 0.6, g = 0.85, b = 1.0 },   -- slightly cyan
  mk2 = { r = 0.4, g = 0.7,  b = 1.0 },   -- more blue
  mk3 = { r = 0.2, g = 0.5,  b = 1.0 },   -- bright blue
  mk4 = { r = 0.4, g = 0.2,  b = 0.9 },   -- blue-purple
}

local prototypes = {}

-- ============================================================
-- COLD & HOT PLASMA FLUIDS (4 tiers)
-- ============================================================
for index, suffix in ipairs(balance.level_order) do
  local tier = balance.tiers[suffix]
  local colors = plasma_colors[index]
  local cold_name = "stellar-plasma-cold-" .. suffix
  local hot_name = "stellar-plasma-hot-" .. suffix

  -- Cold plasma
  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = cold_name,
    icon = cold_plasma_icon,
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-a[plasma]-" .. index,
    default_temperature = balance.plasma.cold_temperature,
    max_temperature = tier.temperature,
    heat_capacity = balance.plasma.heat_capacity,
    base_color = {colors.color[1] * 0.45, colors.color[2] * 0.45, colors.color[3] * 0.45},
    flow_color = {colors.color[1] * 0.75, colors.color[2] * 0.75, colors.color[3] * 0.75},
    visualization_color = colors.color,
    draw_as_glow = false,
    auto_barrel = false
  }

  -- Hot plasma
  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = hot_name,
    icon = hot_plasma_icon,
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-b[plasma-hot]-" .. index,
    default_temperature = balance.plasma.cold_temperature,
    max_temperature = tier.temperature,
    heat_capacity = balance.plasma.heat_capacity,
    base_color = colors.color,
    flow_color = colors.glow,
    visualization_color = colors.glow,
    gas_temperature = tier.temperature - balance.plasma.temperature_margin,
    draw_as_glow = true,
    auto_barrel = false
  }
end

-- ============================================================
-- STELLAR STEAM FLUIDS MK1-MK4 (4 separate fluids)
-- ============================================================
-- Each tier has its own steam fluid with different temperature.
-- Heat capacity: 0.2 kJ (same as vanilla steam)
-- Default temperature: 15°C
-- Max temperature: per-tier calculated temperature
for index, suffix in ipairs(balance.level_order) do
  local steam_temp = balance.steam.temperature[suffix]
  local colors = steam_colors[suffix]
  local steam_name = "stellar-steam-" .. suffix

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = steam_name,
    icon = steam_icon_base .. suffix .. ".png",
    icon_size = 64,
    subgroup = "fluid",
    order = "z[stellar-energy]-c[steam]-" .. index,
    default_temperature = balance.steam.reference_temperature, -- 15°C
    max_temperature = steam_temp,
    heat_capacity = tostring(balance.steam.heat_capacity) .. "kJ", -- "0.2kJ"
    base_color = {colors.r * 0.5, colors.g * 0.5, colors.b * 0.5},
    flow_color = {colors.r * 0.8, colors.g * 0.8, colors.b * 0.8},
    visualization_color = {colors.r, colors.g, colors.b},
    draw_as_glow = false,
    auto_barrel = false,
    -- Steam is a gas at operating temperature
    gas_temperature = steam_temp,
  }
end

data:extend(prototypes)