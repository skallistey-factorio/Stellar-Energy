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

-- Generator icons: MK1-MK4
local generator_icons = {
  [1] = "__stellar-energy__/graphics/icons/generator-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/generator-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/generator-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/generator-icon-mk4.png"
}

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

  -- PLASMA GENERATOR
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-generator-" .. suffix,
    icon = generator_icons[level],
    icon_size = 128,
    subgroup = "stellar-energy",
    order = "d[plasma-generator]-" .. level,
    place_result = "stellar-plasma-generator-" .. suffix,
    stack_size = 1
  }
end

-- Empty fuel cell (section 7): crafted in assembling machine MK3, 60 s, 1 output.
items[#items + 1] = {
  type = "item",
  name = "stellar-plasma-fuel-cell-empty",
  icon = "__stellar-energy__/graphics/icons/plasma-fuel-cell-empty.png",
  icon_size = 128,
  subgroup = "stellar-energy-fuel",
  order = "z[plasma-fuel-cell-empty]",
  stack_size = 50
}

data:extend(items)
