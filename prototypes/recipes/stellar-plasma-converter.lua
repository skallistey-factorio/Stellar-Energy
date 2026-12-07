local balance = require("config.balance")
local converter = balance.recipes.stellar_plasma_converter
local conversion = balance.recipes.stellar_plasma

data:extend({
  {
    type = "recipe",
    name = "stellar-plasma-converter",
    categories = {"crafting"},
    enabled = false,
    energy_required = converter.energy_required,
    ingredients = converter.ingredients,
    results = {
      {type = "item", name = "stellar-plasma-converter", amount = converter.results}
    },
    allow_productivity = false,
    allow_quality = false
  },
  {
    type = "recipe",
    name = "stellar-plasma",
    categories = {"stellar-energy-conversion"},
    enabled = false,
    energy_required = conversion.energy_required,
    ingredients = conversion.ingredients,
    results = {
      {type = "fluid", name = "stellar-plasma", amount = conversion.results, temperature = balance.stellar_plasma.temperature}
    },
    allow_productivity = false,
    allow_quality = false
  }
})
