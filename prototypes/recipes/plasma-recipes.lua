-- ============================================================
-- STELLAR ENERGY - RECIPES MK1-MK4
-- ============================================================
--
-- All ingredient amounts, product amounts and craft times come
-- from config.balance. This file only assembles the
-- recipe prototypes; it contains no hard-coded gameplay numbers.
-- ============================================================

local balance = require("config.balance")

local recipes = {}

for _, suffix in ipairs(balance.level_order) do
  local building = balance.building_recipes[suffix]
  local seed = balance.cold_plasma_seed.recipes[suffix]
  local filled = balance.filled_fuel_cell.ingredients_per_tier[suffix]

  local function add_item_recipe(name, entry, category)
    local recipe = {
      type = "recipe",
      name = name,
      enabled = false,
      energy_required = entry.energy_required,
      ingredients = table.deepcopy(entry.ingredients),
      results = {{type = "item", name = name, amount = entry.result_count}}
    }
    if category then
      recipe.category = category
    end
    recipes[#recipes + 1] = recipe
  end

  -- Reactor building recipe.
  add_item_recipe("stellar-plasma-reactor-" .. suffix, building.reactor)

  -- Heater building recipe.
  add_item_recipe("stellar-plasma-heater-" .. suffix, building.heater)

  -- Industrial generator building recipe.
  add_item_recipe("stellar-plasma-generator-" .. suffix, building.generator)

  -- Filled fuel cell recipe (Chemical Plant, 30s).
  recipes[#recipes + 1] = {
    type = "recipe",
    name = "stellar-plasma-fuel-" .. suffix,
    category = "chemistry",
    enabled = false,
    energy_required = balance.filled_fuel_cell.craft_time,
    ingredients = table.deepcopy(filled),
    results = {{type = "item", name = "stellar-plasma-fuel-" .. suffix, amount = balance.filled_fuel_cell.result_count}},
    allow_productivity = false
  }

  -- Cold plasma seed recipe (Chemical Plant, 30s, 100 output).
  recipes[#recipes + 1] = {
    type = "recipe",
    name = "stellar-plasma-seed-" .. suffix,
    category = "chemistry",
    enabled = false,
    energy_required = balance.cold_plasma_seed.craft_time,
    ingredients = table.deepcopy(seed.ingredients),
    results = {
      {type = "fluid", name = "stellar-plasma-cold-" .. suffix, amount = balance.cold_plasma_seed.result_amount}
    },
    allow_productivity = false
  }

  -- Reactor operation recipe (custom category per tier, 15s = 900 ticks).
  -- 2000 cold plasma + 1 fuel cell -> 10 hot plasma
  recipes[#recipes + 1] = {
    type = "recipe",
    name = "stellar-reactor-process-" .. suffix,
    category = "stellar-reactor-" .. suffix,
    enabled = false,
    hidden = true, -- Hidden from crafting menu, used by reactor entity
    energy_required = balance.plasma.reactor_cycle_ticks / 60, -- 15 seconds
    ingredients = {
      {type = "fluid", name = "stellar-plasma-cold-" .. suffix, amount = balance.plasma.reactor_cold_plasma_per_cycle},
      {type = "item",  name = "stellar-plasma-fuel-" .. suffix,   amount = balance.plasma.reactor_fuel_cells_per_cycle},
    },
    results = {
      {type = "fluid", name = "stellar-plasma-hot-" .. suffix, amount = balance.plasma.reactor_hot_plasma_per_cycle},
    },
    allow_productivity = false,
    allow_quality = false,
    show_amount_in_title = false,
  }
end

-- Empty fuel cell recipe (Assembling Machine 3 only, 60s).
recipes[#recipes + 1] = {
  type = "recipe",
  name = "stellar-plasma-fuel-cell-empty",
  category = "stellar-empty-fuel-cell",
  enabled = false,
  energy_required = balance.empty_fuel_cell.craft_time,
  ingredients = table.deepcopy(balance.empty_fuel_cell.ingredients),
  results = {{type = "item", name = "stellar-plasma-fuel-cell-empty", amount = balance.empty_fuel_cell.result_count}},
  allow_productivity = false
}

data:extend(recipes)