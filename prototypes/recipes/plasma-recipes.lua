local equipment = {
  {level = 1, reactor = "stellar-plasma-reactor-mk1", heater = "stellar-plasma-heater-mk1", turbine = "stellar-plasma-turbine-mk1", generator = "stellar-plasma-generator-mk1", turbines_required = 172, fuel = "stellar-plasma-fuel-mk1", cold = "stellar-plasma-cold-mk1", ingredients = {
    {type = "item", name = "steel-plate", amount = 120}, {type = "item", name = "processing-unit", amount = 40}, {type = "item", name = "low-density-structure", amount = 40}, {type = "item", name = "engine-unit", amount = 20}
  }},
  {level = 2, reactor = "stellar-plasma-reactor-mk2", heater = "stellar-plasma-heater-mk2", turbine = "stellar-plasma-turbine-mk2", generator = "stellar-plasma-generator-mk2", turbines_required = 430, fuel = "stellar-plasma-fuel-mk2", cold = "stellar-plasma-cold-mk2", ingredients = {
    {type = "item", name = "steel-plate", amount = 180}, {type = "item", name = "processing-unit", amount = 80}, {type = "item", name = "superconductor", amount = 30}, {type = "item", name = "low-density-structure", amount = 80}
  }},
  {level = 3, reactor = "stellar-plasma-reactor-mk3", heater = "stellar-plasma-heater-mk3", turbine = "stellar-plasma-turbine-mk3", generator = "stellar-plasma-generator-mk3", turbines_required = 1074, fuel = "stellar-plasma-fuel-mk3", cold = "stellar-plasma-cold-mk3", ingredients = {
    {type = "item", name = "tungsten-plate", amount = 160}, {type = "item", name = "processing-unit", amount = 160}, {type = "item", name = "superconductor", amount = 80}, {type = "item", name = "carbon-fiber", amount = 80}
  }},
  {level = 4, reactor = "stellar-plasma-reactor-mk4", heater = "stellar-plasma-heater-mk4", turbine = "stellar-plasma-turbine-mk4", generator = "stellar-plasma-generator-mk4", turbines_required = 2685, fuel = "stellar-plasma-fuel-mk4", cold = "stellar-plasma-cold-mk4", ingredients = {
    {type = "item", name = "tungsten-plate", amount = 260}, {type = "item", name = "quantum-processor", amount = 120}, {type = "item", name = "supercapacitor", amount = 100}, {type = "item", name = "cryogenic-plant", amount = 20}
  }}
}

local recipes = {}
for _, entry in ipairs(equipment) do
  local suffix = "mk" .. entry.level
  local function add_item_recipe(name, ingredients, time)
    recipes[#recipes + 1] = {
      type = "recipe",
      name = name,
      enabled = false,
      energy_required = time,
      ingredients = ingredients,
      results = {{type = "item", name = name, amount = 1}}
    }
  end

  add_item_recipe(entry.reactor, entry.ingredients, 30 + entry.level * 10)
  add_item_recipe(entry.heater, {
    {type = "item", name = "steel-plate", amount = 100 + entry.level * 60},
    {type = "item", name = "pipe", amount = 30 + entry.level * 20},
    {type = "item", name = "processing-unit", amount = 30 + entry.level * 30},
    {type = "item", name = "heat-exchanger", amount = 2 + entry.level}
  }, 25 + entry.level * 8)
  add_item_recipe(entry.turbine, {
    {type = "item", name = "steel-plate", amount = 40 + entry.level * 20},
    {type = "item", name = "iron-gear-wheel", amount = 20 + entry.level * 10},
    {type = "item", name = "pipe", amount = 20 + entry.level * 10},
    {type = "item", name = "processing-unit", amount = 10 + entry.level * 10}
  }, 12 + entry.level * 4)
  -- The industrial generator is the compact replacement for the full
  -- matching bank of standard plasma turbines documented for this tier.
  add_item_recipe(entry.generator, {
    {type = "item", name = entry.turbine, amount = entry.turbines_required}
  }, 30 + entry.level * 10)

  local fuel_ingredients = {
    {type = "item", name = entry.level == 1 and "uranium-235" or "stellar-plasma-fuel-mk" .. (entry.level - 1), amount = 1},
    {type = "item", name = "processing-unit", amount = 2 + entry.level * 3},
    {type = "item", name = entry.level < 3 and "steel-plate" or "tungsten-plate", amount = 5 + entry.level * 5}
  }
  if entry.level == 1 then fuel_ingredients[#fuel_ingredients + 1] = {type = "item", name = "sulfur", amount = 10} end
  if entry.level >= 2 then fuel_ingredients[#fuel_ingredients + 1] = {type = "item", name = "superconductor", amount = 2 + entry.level * 3} end
  if entry.level >= 3 then fuel_ingredients[#fuel_ingredients + 1] = {type = "item", name = "carbon-fiber", amount = 5 + entry.level * 5} end
  if entry.level == 4 then fuel_ingredients[#fuel_ingredients + 1] = {type = "item", name = "quantum-processor", amount = 10} end
  add_item_recipe(entry.fuel, fuel_ingredients, 12 + entry.level * 4)

  recipes[#recipes + 1] = {
    type = "recipe",
    name = "stellar-plasma-seed-" .. suffix,
    categories = {"chemistry"},
    enabled = false,
    energy_required = 10 + entry.level * 5,
    ingredients = {
      {type = "item", name = entry.level == 1 and "sulfur" or "stellar-plasma-fuel-mk" .. (entry.level - 1), amount = 10},
      {type = "fluid", name = "water", amount = 1000}
    },
    results = {{type = "fluid", name = entry.cold, amount = 1000}},
    allow_productivity = false
  }
end

data:extend(recipes)
