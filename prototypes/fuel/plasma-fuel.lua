local balance = require("config.balance")

local fuel_icons = {
  [1] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk4.png"
}

local items = {}
for index, suffix in ipairs(balance.level_order) do
  local level = balance.fuel[suffix]

  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-fuel-" .. suffix,
    icon = fuel_icons[index],
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-" .. string.char(96 + index) .. "[" .. suffix .. "]",
    stack_size = balance.fuel.stack_size,
    fuel_categories = {"stellar-fusion-" .. suffix},
    fuel_value = balance.fuel_value(suffix),
    fuel_acceleration_multiplier = balance.fuel.acceleration_multiplier,
    fuel_top_speed_multiplier = balance.fuel.top_speed_multiplier
  }
end

data:extend(items)