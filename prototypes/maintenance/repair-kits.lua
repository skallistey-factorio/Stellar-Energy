local common = require("config.maintenance.common")
local groups = {
  require("config.maintenance.starlight-collector"),
  require("config.maintenance.starlight-processor"),
  require("config.maintenance.starlight-transmission"),
  require("config.maintenance.stellar-plasma-converter"),
  require("config.maintenance.stellar-plasma-generator"),
  require("config.maintenance.docking")
}
local items, recipes = {}, {}
local function add_group(group)
  if group[1] and not group.entity then
    for _, entry in ipairs(group) do add_group(entry) end
    return
  end
  for _, part in ipairs(group.constructions) do
    local name = "stellar-repair-kit-" .. group.entity .. "-" .. part[1]
    items[#items + 1] = {
      type = "item", name = name,
      icon = "__base__/graphics/icons/repair-pack.png", icon_size = 64,
      subgroup = "intermediate-product", order = "z[stellar-repair-kit]-" .. group.entity .. "-" .. part[1],
      stack_size = 10,
      fuel_categories = {"stellar-maintenance"},
      fuel_value = tostring((common.repair_duration_seconds or 10)) .. "MJ",
      fuel_emissions_multiplier = 0
    }
    local rule = (common.recipes and common.recipes[name]) or common.default_recipe
    recipes[#recipes + 1] = {
      type = "recipe", name = name, enabled = true,
      energy_required = rule.energy_required or common.default_recipe.energy_required,
      ingredients = rule.ingredients or common.default_recipe.ingredients,
      results = {{type = "item", name = name, amount = rule.result_amount or 1}},
      allow_productivity = false, allow_quality = false
    }
  end
end
for _, group in ipairs(groups) do add_group(group) end
data:extend(items)
data:extend(recipes)
