-- Construction kit for the permanent, hub-less Stellar Orbit station.
-- The starter pack is consumed here; the runtime system uses its prototype
-- as the quality/template source when creating the station platform.
data:extend({
  {
    type = "recipe",
    name = "stellar-station-construction-kit",
    categories = {"crafting"},
    enabled = false,
    energy_required = 60,
    ingredients = {
      {type = "item", name = "space-platform-starter-pack", amount = 1},
      {type = "item", name = "satellite", amount = 1}
    },
    results = {
      {type = "item", name = "stellar-station-construction-kit", amount = 1}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
