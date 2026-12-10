local balance = require("config.balance")

local cold_icons = {
  [1] = "__stellar-energy__/graphics/fluids/cold-plasma-MK1.png",
  [2] = "__stellar-energy__/graphics/fluids/cold-plasma-MK2.png",
  [3] = "__stellar-energy__/graphics/fluids/cold-plasma-MK3.png",
  [4] = "__stellar-energy__/graphics/fluids/cold-plasma-MK4.png"
}

local hot_icons = {
  [1] = "__stellar-energy__/graphics/fluids/hot-plasma-MK1.png",
  [2] = "__stellar-energy__/graphics/fluids/hot-plasma-MK2.png",
  [3] = "__stellar-energy__/graphics/fluids/hot-plasma-MK3.png",
  [4] = "__stellar-energy__/graphics/fluids/hot-plasma-MK4.png"
}

local steam_icons = {
  [1] = "__stellar-energy__/graphics/fluids/steam-mk1.png",
  [2] = "__stellar-energy__/graphics/fluids/steam-mk2.png",
  [3] = "__stellar-energy__/graphics/fluids/steam-mk3.png",
  [4] = "__stellar-energy__/graphics/fluids/steam-mk4.png"
}

-- Colors and visual settings stay here; balance numbers (temperature,
-- heat capacity, default temperature) come from config.balance.
local cold_plasma_colors = {
  [1] = {color = {0.45, 0.65, 0.88}, glow  = {0.52, 0.70, 0.90}},
  [2] = {color = {0.32, 0.50, 0.82}, glow  = {0.40, 0.58, 0.88}},
  [3] = {color = {0.07, 0.30, 0.72}, glow  = {0.12, 0.38, 0.82}},
  [4] = {color = {0.36, 0.22, 0.68}, glow  = {0.44, 0.30, 0.78}}
}

local hot_plasma_colors = {
  [1] = {color = {0.62, 0.78, 1.00}, glow  = {0.75, 0.88, 1.00}},
  [2] = {color = {0.48, 0.67, 1.00}, glow  = {0.62, 0.78, 1.00}},
  [3] = {color = {0.12, 0.42, 0.95}, glow  = {0.25, 0.58, 1.00}},
  [4] = {color = {0.52, 0.32, 0.88}, glow  = {0.68, 0.48, 1.00}}
}

local steam_colors = {
  [1] = {color = {0.70, 0.82, 0.94}, glow  = {0.82, 0.91, 1.00}},
  [2] = {color = {0.58, 0.72, 0.92}, glow  = {0.72, 0.84, 1.00}},
  [3] = {color = {0.25, 0.48, 0.88}, glow  = {0.40, 0.62, 1.00}},
  [4] = {color = {0.55, 0.35, 0.82},glow  = {0.70, 0.52, 0.95}}
}

local prototypes = {}
for index, suffix in ipairs(balance.level_order) do
  local tier = balance.tiers[suffix]
  local cold_colors = cold_plasma_colors[index]
  local hot_colors = hot_plasma_colors[index]
  local cold_name = "stellar-plasma-cold-" .. suffix
  local hot_name = "stellar-plasma-hot-" .. suffix

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = cold_name,
    icon = cold_icons[index],
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-a[plasma]-" .. index,
    default_temperature = balance.plasma.cold_temperature,
    max_temperature = tier.temperature,
    heat_capacity = balance.plasma.heat_capacity,
    base_color = {cold_colors.color[1] * 0.45, cold_colors.color[2] * 0.45, cold_colors.color[3] * 0.45},
    flow_color = {cold_colors.color[1] * 0.75, cold_colors.color[2] * 0.75, cold_colors.color[3] * 0.75},
    visualization_color = cold_colors.color,
    draw_as_glow = false,
    auto_barrel = false
  }

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = hot_name,
    icon = hot_icons[index],
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-b[plasma-hot]-" .. index,
    default_temperature = balance.plasma.cold_temperature,
    max_temperature = tier.temperature,
    heat_capacity = balance.plasma.heat_capacity,
    base_color = hot_colors.color,
    flow_color = hot_colors.glow,
    visualization_color = hot_colors.glow,
    gas_temperature = tier.temperature - balance.plasma.temperature_margin,
    draw_as_glow = true,
    auto_barrel = false
  }

  -- PER-TIER STEAM (section 4/5): each heater produces steam of its tier;
  -- each generator consumes steam of its tier. No shared steam between tiers.
  local scolors = steam_colors[index]
  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = "stellar-steam-" .. suffix,
    icon = steam_icons[index],
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-c[steam]-" .. index,
    default_temperature = balance.steam.reference_temperature,
    max_temperature = balance.steam.temperatures[suffix],
    heat_capacity = tostring(balance.steam.heat_capacity) .. "kJ",
    base_color = {scolors.color[1] * 0.5, scolors.color[2] * 0.5, scolors.color[3] * 0.5},
    flow_color = {scolors.color[1] * 0.9, scolors.color[2] * 0.9, scolors.color[3] * 0.9},
    visualization_color = scolors.color,
    gas_temperature = balance.steam.temperatures[suffix] + 100,
    draw_as_glow = true,
    auto_barrel = false
  }
end

prototypes[#prototypes + 1] = {
  type = "fluid",
  name = "stellar-concentrated-starlight",
  icon = "__stellar-energy__/graphics/fluids/Concentrated Starlight.png",
  icon_size = 128,
  subgroup = "fluid",
  order = "z[stellar-energy]-d[concentrated-starlight]",
  default_temperature = 15,
  max_temperature = 1000,
  heat_capacity = "1kJ",
  base_color = {0.95, 0.62, 0.12},
  flow_color = {1.0, 0.82, 0.32},
  visualization_color = {1.0, 0.78, 0.22},
  draw_as_glow = true,
  auto_barrel = false
}

local stellar_plasma = balance.stellar_plasma
prototypes[#prototypes + 1] = {
  type = "fluid",
  name = "stellar-plasma",
  icon = "__stellar-energy__/graphics/fluids/Stellar-Plasma-icon.png",
  icon_size = 1024,
  subgroup = "fluid",
  order = "z[stellar-energy]-e[stellar-plasma]",
  default_temperature = stellar_plasma.reference_temperature,
  max_temperature = stellar_plasma.temperature,
  heat_capacity = tostring(stellar_plasma.heat_capacity_joules_per_degree / 1000000000) .. "GJ",
  base_color = {0.92, 0.72, 0.22},
  flow_color = {1.0, 0.9, 0.48},
  visualization_color = {1.0, 0.82, 0.3},
  draw_as_glow = true,
  auto_barrel = false
}

data:extend(prototypes)