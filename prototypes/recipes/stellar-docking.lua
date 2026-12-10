data:extend({
  {
    type = "item",
    name = "stellar-station-docking-clamp",
    icon = "__stellar-energy__/graphics/icons/Stellar-Station-Docking-Node-icon.png",
    icon_size = 256,
    subgroup = "stellar-energy",
    order = "z[docking]-a[station-clamp]",
    place_result = "stellar-station-docking-clamp",
    stack_size = 10
  },
  {
    type = "item",
    name = "stellar-ship-docking-clamp",
    icon = "__stellar-energy__/graphics/icons/Stellar-Platform-Docking-Adapter-icon.png",
    icon_size = 256,
    subgroup = "stellar-energy",
    order = "z[docking]-b[ship-clamp]",
    place_result = "stellar-ship-docking-clamp",
    stack_size = 10
  },
  {
    type = "recipe",
    name = "stellar-station-docking-clamp",
    enabled = true,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "processing-unit", amount = 5}
    },
    results = {{type = "item", name = "stellar-station-docking-clamp", amount = 1}}
  },
  {
    type = "recipe",
    name = "stellar-ship-docking-clamp",
    enabled = true,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "steel-plate", amount = 20},
      {type = "item", name = "processing-unit", amount = 5}
    },
    results = {{type = "item", name = "stellar-ship-docking-clamp", amount = 1}}
  }
})
