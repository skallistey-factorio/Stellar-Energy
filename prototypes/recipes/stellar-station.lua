-- Build the core manually on a normal Space Age platform at Stellar Orbit.
data:extend({
  {
    type = "item",
    name = "stellar-station-core",
    icon = "__space-age__/graphics/icons/space-platform-starter-pack.png",
    icon_size = 64,
    subgroup = "stellar-energy",
    order = "z[stellar-station-core]",
    place_result = "stellar-station-core",
    stack_size = 1,
    weight = 1 * tons
  },
  {
    type = "recipe",
    name = "stellar-station-core",
    categories = {"crafting"},
    enabled = false,
    energy_required = 60,
    ingredients = {
      {type = "item", name = "processing-unit", amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
      {type = "item", name = "rocket-fuel", amount = 100}
    },
    results = {
      {type = "item", name = "stellar-station-core", amount = 1}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
