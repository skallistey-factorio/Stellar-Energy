-- The kit creates a separate Stellar Station platform. The Station Core
-- placement marker triggers replacement of that station's vanilla hub with
-- a dedicated Space Age hub prototype.
data:extend({
  {
    type = "recipe", name = "stellar-station-construction-kit",
    categories = {"crafting"}, enabled = false, energy_required = 60,
    ingredients = {
      {type = "item", name = "space-platform-starter-pack", amount = 1},
      {type = "item", name = "processing-unit", amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
      {type = "item", name = "rocket-fuel", amount = 100}
    },
    results = {{type = "item", name = "stellar-station-construction-kit", amount = 1}},
    allow_productivity = false, allow_quality = false
  },
  {
    type = "item", name = "stellar-station-core",
    icon = "__stellar-energy__/graphics/icons/Stellar-Station-Core-icon.png",
    icon_size = 1024, subgroup = "stellar-energy",
    order = "z[stellar-station-core]",
    place_result = "stellar-station-core",
    stack_size = 1, weight = 1 * tons
  },
  {
    type = "recipe", name = "stellar-station-core",
    categories = {"crafting"}, enabled = false, energy_required = 60,
    ingredients = {
      {type = "item", name = "processing-unit", amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
      {type = "item", name = "rocket-fuel", amount = 100}
    },
    results = {{type = "item", name = "stellar-station-core", amount = 1}},
    allow_productivity = false, allow_quality = false
  }
})
