-- Hidden native burner used to perform one maintenance repair cycle.
-- Each active construction gets its own instance, so every repair has an
-- independent LuaBurner and a real engine-managed fuel burn.

local common = require("config.maintenance.common")

local source = data.raw["assembling-machine"]
  and data.raw["assembling-machine"]["assembling-machine-1"]

if not source then
  error("Stellar Energy: base assembling-machine-1 prototype is required for maintenance burners")
end

local cycle_seconds = common.repair_duration_seconds or 10
local burner = table.deepcopy(source)

burner.name = "stellar-maintenance-burner"
burner.icon = "__base__/graphics/icons/repair-pack.png"
burner.icon_size = 64
burner.flags = {
  "placeable-off-grid",
  "not-on-map",
  "not-blueprintable",
  "not-deconstructable",
  "not-repairable",
  "not-flammable",
  "not-upgradable",
  "not-in-kill-statistics",
  "not-in-made-in",
  "no-automated-item-insertion",
  "no-automated-item-removal"
}
burner.selectable_in_game = false
burner.minable = nil
burner.placeable_by = nil
burner.max_health = 1000000
burner.collision_box = {{0, 0}, {0, 0}}
burner.selection_box = {{0, 0}, {0, 0}}
burner.collision_mask = {layers = {}}
burner.tile_width = 1
burner.tile_height = 1
burner.fast_replaceable_group = nil
burner.next_upgrade = nil

-- The actual device is invisible; only the maintenance GUI shows its burn.
burner.graphics_set = nil
burner.graphics_set_flipped = nil
burner.working_sound = nil
burner.dying_explosion = nil
burner.corpse = nil
burner.water_reflection = nil
burner.draw_copper_wires = false
burner.draw_circuit_wires = false
burner.circuit_wire_max_distance = 0
burner.circuit_connector = nil
burner.circuit_connector_flipped = nil
burner.show_recipe_icon = false
burner.show_recipe_icon_on_map = false

burner.energy_source = {
  type = "burner",
  fuel_categories = {"stellar-maintenance"},
  fuel_inventory_size = 1,
  effectivity = 1,
  emissions_per_minute = {pollution = 0},
  hide_from_stats = true,
  auto_refuel = false
}
burner.energy_usage = "1MW"
burner.crafting_speed = 1
burner.crafting_categories = {"stellar-maintenance"}
burner.fixed_recipe = "stellar-maintenance-burn-cycle"
burner.disabled_when_recipe_not_researched = false
burner.module_slots = 0
burner.allowed_effects = {}
burner.quality_affects_energy_usage = false
burner.ingredient_count = 0
burner.max_item_product_count = 0

-- Empty inputs and outputs are intentional. The machine runs only while
-- repair logic enables it and a repair kit is burning in its native burner.
local cycle_recipe = {
  type = "recipe",
  name = "stellar-maintenance-burn-cycle",
  category = "stellar-maintenance",
  enabled = true,
  hidden = true,
  hide_from_player_crafting = true,
  hide_from_stats = true,
  allow_productivity = false,
  allow_quality = false,
  allow_decomposition = false,
  ingredients = {},
  results = {},
  energy_required = cycle_seconds,
  icon = "__base__/graphics/icons/repair-pack.png",
  icon_size = 64
}

data:extend({cycle_recipe, burner})
