local hot_icon = "__stellar-energy__/graphics/fluids/hot-plasma.png"
local cold_icon = "__stellar-energy__/graphics/fluids/cold-plasma.png"

local fluids = {
  { level = 1, color = {0.15, 0.85, 1.00}, glow = {0.20, 0.90, 1.00}, temperature = 12000 },
  { level = 2, color = {0.25, 0.55, 1.00}, glow = {0.30, 0.65, 1.00}, temperature = 14000 },
  { level = 3, color = {0.55, 0.25, 1.00}, glow = {0.65, 0.35, 1.00}, temperature = 16000 },
  { level = 4, color = {1.00, 0.25, 0.70}, glow = {1.00, 0.35, 0.80}, temperature = 18000 }
}

local prototypes = {}
for _, fluid in ipairs(fluids) do
  local suffix = "mk" .. fluid.level
  local cold_name = "stellar-plasma-cold-" .. suffix
  local hot_name = "stellar-plasma-hot-" .. suffix

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = cold_name,
    icon = cold_icon,
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-a[plasma]-" .. fluid.level,
    default_temperature = 300,
    max_temperature = fluid.temperature,
    heat_capacity = "10kJ",
    base_color = {fluid.color[1] * 0.45, fluid.color[2] * 0.45, fluid.color[3] * 0.45},
    flow_color = {fluid.color[1] * 0.75, fluid.color[2] * 0.75, fluid.color[3] * 0.75},
    visualization_color = fluid.color,
    draw_as_glow = false,
    auto_barrel = false
  }

  prototypes[#prototypes + 1] = {
    type = "fluid",
    name = hot_name,
    icon = hot_icon,
    icon_size = 128,
    subgroup = "fluid",
    order = "z[stellar-energy]-b[plasma-hot]-" .. fluid.level,
    default_temperature = 300,
    max_temperature = fluid.temperature,
    heat_capacity = "10kJ",
    base_color = fluid.color,
    flow_color = fluid.glow,
    visualization_color = fluid.glow,
    gas_temperature = fluid.temperature - 500,
    draw_as_glow = true,
    auto_barrel = false
  }
end

data:extend(prototypes)
