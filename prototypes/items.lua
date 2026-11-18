local reactor_icon = "__stellar-energy__/graphics/icons/reactor.png"
local heater_icon = "__stellar-energy__/graphics/icons/plasma-heater.png"
local turbine_icon = "__base__/graphics/icons/steam-turbine.png"
local generator_icon = "__base__/graphics/icons/steam-turbine.png"

local items = {}
for level = 1, 4 do
  local suffix = "mk" .. level
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-reactor-" .. suffix,
    icon = reactor_icon,
    icon_size = 128,
    subgroup = "stellar-energy",
    order = "a[plasma-reactor]-" .. level,
    place_result = "stellar-plasma-reactor-" .. suffix,
    stack_size = 1
  }
  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-heater-" .. suffix,
    icon = heater_icon,
    icon_size = 128,
    subgroup = "stellar-energy",
    order = "b[plasma-heater]-" .. level,
    place_result = "stellar-plasma-heater-" .. suffix,
    stack_size = 1
  }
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
