-- Shared maintenance defaults. Tune all repair-kit recipes here.
return {
  enabled = true,
  -- Maintenance logic checks active machine wear at this interval.
  tick_interval = 50,
  wear_per_working_hour = 1.0,
  repair_step_percent = 1,
  repair_kits_per_step = 1,
  repair_duration_seconds = 10,
  -- Each repair-kit type receives six physical slots (up to 600 items).
  inventory_slots_per_kit = 6,
  inventory_layout_version = 2,
  performance_floor = 0.10,
  -- One centralized fast handler refreshes active repairs and open panels.
  gui_refresh_ticks = 2,
  default_recipe = {
    energy_required = 5,
    ingredients = {{type = "item", name = "iron-plate", amount = 2}},
    result_amount = 1
  },
  -- Add an entry keyed by the exact kit prototype name to override one recipe.
  recipes = {}
}
