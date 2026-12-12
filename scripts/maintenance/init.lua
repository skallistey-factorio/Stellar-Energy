local common = require("config.maintenance.common")
local manager = require("scripts.maintenance.manager")
local burner_gui = require("scripts.maintenance.burner_gui")

local M = {}

local SETTING_NAME = "stellar-energy-maintenance-enabled"

local function enabled()
  local setting = settings.global[SETTING_NAME]
  return not setting or setting.value
end

local function apply_setting()
  local value = enabled()
  manager.set_enabled(value)
  burner_gui.set_enabled(value)
end

function M.register()
  manager.register()
  burner_gui.register()

  -- The old wear GUI is intentionally no longer registered.
  -- This callback only samples native burner state for panels that are open.
  script.on_nth_tick(common.gui_refresh_ticks, function()
    if enabled() then burner_gui.on_fast_tick() end
  end)

  script.on_event(defines.events.on_runtime_mod_setting_changed, function(event)
    if event.setting == SETTING_NAME then apply_setting() end
  end)
end

function M.initialize()
  if enabled() then manager.initialize() end
end

return M
