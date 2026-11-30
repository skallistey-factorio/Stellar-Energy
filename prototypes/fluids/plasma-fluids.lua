local balance = require("config.balance")

local hot_icon = "__stellar-energy__/graphics/fluids/hot-plasma.png"
local cold_icon = "__stellar-energy__/graphics/fluids/cold-plasma.png"

-- Colors and visual settings stay here; balance numbers (temperature,
-- heat capacity, default temperature) come from config.balance.
local fluid_colors = {
  [1] = { color = {0.15, 0.85, 1.00}, glow = {0.20, 0.90, 1.00} },
  [2] = { color = {0.25, 0.55, 1.00}, glow = {0.30, 0.65, 1.00} },
  [3] = { color = {0.55, 0.25, 1.00}, glow = {0.65, 0.35, 1.00} },
  [4] = { color = {1.00, 0.25, 0.70}, glow = {1.00, 0.35, 0.80} }
}

local prototypes = {}
for index, suffix in ipairs(balance.level_order) do
  local tier = balance.tiers[suffix]
  local colors = fluid_colors[index]
  local cold_name = "stellar-plasma-cold-" .. suffix
  local hot_name = "stellar-plasma-hot-" .. suffix

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = cold_name,
    icon = cold_icon,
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

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = hot_name,
    icon = hot_icon,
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

data:extend(prototypes)