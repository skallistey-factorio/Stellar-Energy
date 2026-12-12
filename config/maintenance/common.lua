-- Shared maintenance defaults. Tune all repair-kit recipes here.
return {
  enabled = true,
  -- Keep maintenance on its own scheduler interval. Other Stellar Energy
  -- systems already use 58-61 tick handlers.
  tick_interval = 50,
  wear_per_working_hour = 1.0,
  repair_step_percent = 1,
  repair_kits_per_step = 1,
  repair_duration_seconds = 10,
  performance_floor = 0.10,
  gui_refresh_ticks = 30,
  default_recipe = {
    energy_required = 5,
    ingredients = {{type = "item", name = "iron-plate", amount = 2}},
    result_amount = 1
  },
  -- Add an entry keyed by the exact kit prototype name to override one recipe.
  recipes = {}
}
