local balance = require("config.balance")
local recipe = balance.recipes.starlight_processor

data:extend({
  {
    type = "recipe",
    name = "stellar-starlight-processor",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipe.energy_required,
    ingredients = recipe.ingredients,
    results = {
      {type = "item", name = "stellar-starlight-processor", amount = recipe.results}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
