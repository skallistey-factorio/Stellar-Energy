local common = require("config.maintenance.common")
local manager = require("scripts.maintenance.manager")
local burner_gui = require("scripts.maintenance.burner_gui")

local M = {}

function M.register()
  manager.register()
  burner_gui.register()

  -- The old wear GUI is intentionally no longer registered.
  -- This callback only samples native burner state for panels that are open.
  script.on_nth_tick(common.gui_refresh_ticks, function()
    burner_gui.on_fast_tick()
  end)
end

function M.initialize()
  manager.initialize()
end

return M
