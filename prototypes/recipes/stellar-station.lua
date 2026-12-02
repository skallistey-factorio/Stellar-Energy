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
      -- Space Age removes the satellite item. Use its classic core material
      -- cost directly instead: 100 processing units, 100 low-density
      -- structures and 100 rocket fuel.
      {type = "item", name = "processing-unit", amount = 100},
      {type = "item", name = "low-density-structure", amount = 100},
      {type = "item", name = "rocket-fuel", amount = 100}
    },
    results = {
      {type = "item", name = "stellar-station-construction-kit", amount = 1}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
