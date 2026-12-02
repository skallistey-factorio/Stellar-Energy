data:extend({
  {
    type = "item",
    name = "stellar-station-docking-clamp",
    icon = "__base__/graphics/icons/steel-chest.png",
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "z[docking]-a[station-clamp]",
    place_result = "stellar-station-docking-clamp",
    stack_size = 10
  },
  {
    type = "item",
    name = "stellar-ship-docking-clamp",
    icon = "__base__/graphics/icons/steel-chest.png",
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "z[docking]-b[ship-clamp]",
    place_result = "stellar-ship-docking-clamp",
    stack_size = 10
  },
  {
    type = "item",
    name = "stellar-ship-cargo-port",
    icon = "__base__/graphics/icons/steel-chest.png",
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "z[docking]-c[ship-cargo-port]",
    place_result = "stellar-ship-cargo-port",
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
  },
  {
    type = "recipe",
    name = "stellar-ship-cargo-port",
    enabled = true,
    energy_required = 10,
    ingredients = {
      {type = "item", name = "steel-plate", amount = 50},
      {type = "item", name = "processing-unit", amount = 10}
    },
    results = {{type = "item", name = "stellar-ship-cargo-port", amount = 1}}
  }
})
