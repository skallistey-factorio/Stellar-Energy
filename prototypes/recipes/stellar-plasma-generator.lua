local balance = require("config.balance")
local config = balance.recipes.stellar_plasma_generator

data:extend({
  {
    type = "recipe",
    name = "stellar-plasma-generator",
    categories = {"crafting"},
    enabled = false,
    energy_required = config.energy_required,
    ingredients = config.ingredients,
    results = {
      {type = "item", name = "stellar-plasma-generator", amount = config.results}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
