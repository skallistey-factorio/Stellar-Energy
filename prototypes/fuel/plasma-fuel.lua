local balance = require("config.balance")

local fuel_icons = {
  [1] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk4.png"
}

local empty_fuel_cell_icon = "__stellar-energy__/graphics/icons/plasma-fuel-cell-empty.png"

local items = {}

-- Empty fuel cell (used as ingredient for all filled cells)
items[#items + 1] = {
  type = "item",
  name = "stellar-plasma-fuel-cell-empty",
  icon = empty_fuel_cell_icon,
  icon_size = 128,
  subgroup = "stellar-energy-fuel",
  order = "a[empty-fuel-cell]",
  stack_size = 50,
  -- Not a fuel itself, just a crafting ingredient
}

-- Filled fuel cells MK1-MK4
for index, suffix in ipairs(balance.level_order) do
  local level = balance.fuel[suffix]

  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-fuel-" .. suffix,
    icon = fuel_icons[index],
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "b[plasma-fuel]-" .. string.char(96 + index) .. "[" .. suffix .. "]",
    stack_size = balance.fuel.stack_size,
    fuel_categories = {"stellar-fusion-" .. suffix},
    fuel_value = level.value,
    fuel_acceleration_multiplier = balance.fuel.acceleration_multiplier,
    fuel_top_speed_multiplier = balance.fuel.top_speed_multiplier
  }
end

data:extend(items)