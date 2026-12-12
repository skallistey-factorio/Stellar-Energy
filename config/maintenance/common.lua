-- Shared maintenance defaults. Tune all repair-kit recipes here.
return {
  enabled = true,
  -- Spread the global wear scan away from the 30-tick GUI refresh and
  -- other periodic handlers to avoid recurring synchronized workload spikes.
  tick_interval = 53,
  wear_per_working_hour = 1.0,
  repair_step_percent = 1,
  repair_kits_per_step = 1,
  repair_duration_seconds = 10,
  -- Exactly one filtered slot for each of the six repair-kit types.
  inventory_slots_per_kit = 1,
  inventory_layout_version = 3,
  performance_floor = 0.10,
  -- Match the reactor GUI update cadence; item counts are rendered natively.
  gui_refresh_ticks = 30,
  default_recipe = {
    energy_required = 5,
    ingredients = {{type = "item", name = "iron-plate", amount = 2}},
    result_amount = 1
  },
  -- Add an entry keyed by the exact kit prototype name to override one recipe.
  recipes = {}
}
