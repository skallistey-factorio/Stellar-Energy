local balance = require("config.balance")
local recipes = balance.recipes

data:extend({
  {
    type = "recipe",
    name = "stellar-concentrated-starlight-transmitter",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipes.starlight_transmitter.energy_required,
    ingredients = recipes.starlight_transmitter.ingredients,
    results = {{type = "item", name = "stellar-concentrated-starlight-transmitter", amount = 1}},
    allow_productivity = false,
    allow_quality = false
  },
  {
    type = "recipe",
    name = "stellar-concentrated-starlight-receiver",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipes.starlight_receiver.energy_required,
    ingredients = recipes.starlight_receiver.ingredients,
    results = {{type = "item", name = "stellar-concentrated-starlight-receiver", amount = 1}},
    allow_productivity = false,
    allow_quality = false
  }
  ,
  {
    type = "recipe",
    name = "stellar-orbit-starlight-transmitter",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipes.starlight_transmitter.energy_required,
    ingredients = recipes.starlight_transmitter.ingredients,
    results = {{type = "item", name = "stellar-orbit-starlight-transmitter", amount = 1}},
    allow_productivity = false,
    allow_quality = false
  },
  {
    type = "recipe",
    name = "stellar-planet-starlight-receiver",
    categories = {"crafting"},
    enabled = false,
    energy_required = recipes.starlight_receiver.energy_required,
    ingredients = recipes.starlight_receiver.ingredients,
    results = {{type = "item", name = "stellar-planet-starlight-receiver", amount = 1}},
    allow_productivity = false,
    allow_quality = false
  }

})