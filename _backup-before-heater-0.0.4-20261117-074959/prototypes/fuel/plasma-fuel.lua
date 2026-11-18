local fuel_icon = "__stellar-energy__/graphics/icons/plasma-fuel-cell-mk1.png"

data:extend({
  {
    type = "item",
    name = "stellar-plasma-fuel-mk1",
    icon = fuel_icon,
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-a[mk1]",
    stack_size = 50,
    fuel_categories = {"stellar-fusion-mk1"},
    fuel_value = "1GJ",
    fuel_acceleration_multiplier = 1,
    fuel_top_speed_multiplier = 1
  },
  {
    type = "item",
    name = "stellar-plasma-fuel-mk2",
    icon = fuel_icon,
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-b[mk2]",
    stack_size = 50,
    fuel_categories = {"stellar-fusion-mk2"},
    fuel_value = "5GJ",
    fuel_acceleration_multiplier = 1,
    fuel_top_speed_multiplier = 1
  },
  {
    type = "item",
    name = "stellar-plasma-fuel-mk3",
    icon = fuel_icon,
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-c[mk3]",
    stack_size = 50,
    fuel_categories = {"stellar-fusion-mk3"},
    fuel_value = "25GJ",
    fuel_acceleration_multiplier = 1,
    fuel_top_speed_multiplier = 1
  },
  {
    type = "item",
    name = "stellar-plasma-fuel-mk4",
    icon = fuel_icon,
    icon_size = 128,
    subgroup = "stellar-energy-fuel",
    order = "a[plasma-fuel]-d[mk4]",
    stack_size = 50,
    fuel_categories = {"stellar-fusion-mk4"},
    fuel_value = "100GJ",
    fuel_acceleration_multiplier = 1,
    fuel_top_speed_multiplier = 1
  }
})
