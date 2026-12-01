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

-- Item-based recipe: recipe name == result item name, category crafting.
local function add_item_recipe(name, entry, category, hide)
  recipes[#recipes + 1] = {
    type = "recipe",
    name = name,
    categories = {category or "crafting"},
    enabled = false,
    energy_required = entry.energy_required,
    ingredients = table.deepcopy(entry.ingredients),
    results = {{type = "item", name = name, amount = entry.results}},
    allow_productivity = false,
    hide_from_player_crafting = hide or nil
  }
end

-- Item-based recipe where recipe name differs from result item name.
local function add_item_recipe_as(recipe_name, result_name, entry, category)
  recipes[#recipes + 1] = {
    type = "recipe",
    name = recipe_name,
    categories = {category or "crafting"},
    enabled = false,
    energy_required = entry.energy_required,
    ingredients = table.deepcopy(entry.ingredients),
    results = {{type = "item", name = result_name, amount = entry.results}},
    allow_productivity = false
  }
end

-- Fluid-based recipe (cold plasma charge), category chemistry.
local function add_fluid_recipe(name, result_fluid, entry)
  recipes[#recipes + 1] = {
    type = "recipe",
    name = name,
    categories = {"chemistry"},
    enabled = false,
    energy_required = entry.energy_required,
    ingredients = table.deepcopy(entry.ingredients),
    results = {{type = "fluid", name = result_fluid, amount = entry.results}},
    allow_productivity = false
  }
end

for _, suffix in ipairs(balance.level_order) do
  local config = balance.recipes[suffix]

  -- Equipment / fuel (item recipes, crafting category).
  add_item_recipe("stellar-plasma-reactor-" .. suffix, config.reactor)
  add_item_recipe("stellar-plasma-heater-" .. suffix, config.heater)
  add_item_recipe("stellar-plasma-generator-" .. suffix, config.generator)
  -- Old fuel crafting recipes removed; only refill recipes remain.

  -- Cold plasma charge (fluid recipe, chemistry category).
  add_fluid_recipe(
    "stellar-plasma-seed-" .. suffix,
    "stellar-plasma-cold-" .. suffix,
    config.seed
  )

  -- Fuel cell refill (chemistry category): cold plasma + acid + empty cell.
  add_item_recipe_as(
    "stellar-plasma-refill-" .. suffix,
    "stellar-plasma-fuel-" .. suffix,
    config.refill,
    "chemistry"
  )
end

-- Empty fuel cell (single recipe, assembling machine MK3 only).
add_item_recipe("stellar-plasma-fuel-cell-empty", balance.recipes.empty_cell, "stellar-energy-assembly-3", true)

data:extend(recipes)
