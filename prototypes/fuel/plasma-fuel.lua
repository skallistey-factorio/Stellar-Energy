local fuel_icons = {
  [1] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk4.png"
}

local fuel_values = {
  [1] = "1GJ",
  [2] = "5GJ",
  [3] = "25GJ",
  [4] = "100GJ"
}

local items = {}
for level = 1, 4 do
  local suffix = "mk" .. level

  items[#items + 1] = {
    type = "item",
    name = "stellar-plasma-fuel-" .. suffix,
    icon = fuel_icons[level],
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-" .. string.char(96 + level) .. "[" .. suffix .. "]",
    stack_size = 50,
    fuel_categories = {"stellar-fusion-" .. suffix},
    fuel_value = fuel_values[level],
    fuel_acceleration_multiplier = 1,
    fuel_top_speed_multiplier = 1
  }
end

data:extend(items)
