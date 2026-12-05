local balance = require("config.balance")
local recipe = balance.recipes.starlight_collector
local technology = balance.starlight_collector_technology or "space-platform"

data:extend({
  {
    type = "recipe",
    name = "stellar-starlight-collector",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipe.energy_required,
    ingredients = recipe.ingredients,
    results = {
      {type = "item", name = "stellar-starlight-collector", amount = recipe.results}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
