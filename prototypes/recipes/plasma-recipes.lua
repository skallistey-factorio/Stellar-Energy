-- ============================================================
-- STELLAR ENERGY - RECIPES MK1-MK4
-- ============================================================
--
-- All ingredient amounts, product amounts and craft times come
-- from config.balance.recipes. This file only assembles the
-- recipe prototypes; it contains no hard-coded gameplay numbers.
-- ============================================================

local balance = require("config.balance")

local recipes = {}

for _, suffix in ipairs(balance.level_order) do
  local config = balance.recipes[suffix]

  local function add_item_recipe(name, entry)
    recipes[#recipes + 1] = {
      type = "recipe",
      name = name,
      enabled = false,
      energy_required = entry.energy_required,
      ingredients = table.deepcopy(entry.ingredients),
      results = {{type = "item", name = name, amount = entry.results}}
    }
  end

  -- Reactor.
  add_item_recipe("stellar-plasma-reactor-" .. suffix, config.reactor)

  -- Heater.
  add_item_recipe("stellar-plasma-heater-" .. suffix, config.heater)

  -- Industrial generator.
  add_item_recipe("stellar-plasma-generator-" .. suffix, config.generator)

  -- Fuel cell.
  add_item_recipe("stellar-plasma-fuel-" .. suffix, config.fuel)

  -- Cold plasma charge (seed) recipe.
  recipes[#recipes + 1] = {
    type = "recipe",
    name = "stellar-plasma-seed-" .. suffix,
    categories = {"chemistry"},
    enabled = false,
    energy_required = config.seed.energy_required,
    ingredients = table.deepcopy(config.seed.ingredients),
    results = {
      {type = "fluid", name = "stellar-plasma-cold-" .. suffix, amount = config.seed.results}
    },
    allow_productivity = false
  }
end

data:extend(recipes)