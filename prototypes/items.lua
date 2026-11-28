-- Reactor icons: MK1-MK4
local reactor_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}

-- Heater icons: MK1-MK4
local heater_icons = {
  [1] = "__stellar-energy__/graphics/icons/heater-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/heater-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/heater-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/heater-icon-mk4.png"
}

local turbine_icon = "__base__/graphics/icons/steam-turbine.png"
local generator_icon = "__base__/graphics/icons/steam-turbine.png"

local items = {}

for level = 1, 4 do
  local suffix = "mk" .. level

  -- PLASMA REACTOR
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-reactor-" .. suffix,
    icon = reactor_icons[level],
    icon_size = 128,
    subgroup = "stellar-energy",
    order = "a[plasma-reactor]-" .. level,
    place_result = "stellar-plasma-reactor-" .. suffix,
    stack_size = 1
  }

  -- PLASMA HEATER
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-heater-" .. suffix,
    icon = heater_icons[level],
    icon_size = 128,
    subgroup = "stellar-energy",
    order = "b[plasma-heater]-" .. level,
    place_result = "stellar-plasma-heater-" .. suffix,
    stack_size = 1
  }

  -- PLASMA TURBINE
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-turbine-" .. suffix,
    icon = turbine_icon,
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "c[plasma-turbine]-" .. level,
    place_result = "stellar-plasma-turbine-" .. suffix,
    stack_size = 10
  }

  -- PLASMA GENERATOR
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-generator-" .. suffix,
    icon = generator_icon,
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "d[plasma-generator]-" .. level,
    place_result = "stellar-plasma-generator-" .. suffix,
    stack_size = 1
  }
end

data:extend(items)