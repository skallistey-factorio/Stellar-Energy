-- Stellar Station foundation is crafted only in Assembling Machine 3.
data:extend({
  {
    type = "recipe",
    name = "stellar-station-foundation",
    categories = {"stellar-energy-assembly-3"},
    enabled = false,
    energy_required = 15,
    ingredients = {
      {type = "item", name = "space-platform-foundation", amount = 100},
      {type = "item", name = "steel-plate", amount = 500},
      {type = "item", name = "iron-plate", amount = 500},
      {type = "item", name = "processing-unit", amount = 500},
      {type = "item", name = "plastic-bar", amount = 500},
      {type = "fluid", name = "lubricant", amount = 2000}
    },
    results = {
      {type = "item", name = "stellar-station-foundation", amount = 1}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
