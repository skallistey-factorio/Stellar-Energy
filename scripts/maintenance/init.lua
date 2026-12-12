local common = require("config.maintenance.common")
local manager = require("scripts.maintenance.manager")
local gui = require("scripts.maintenance.gui")

local M = {}

function M.register()
  manager.register()
  gui.register()

  -- One small fast-tick callback serves only active repair jobs and open
  -- maintenance panels. It never scans all maintained buildings.
  script.on_nth_tick(common.gui_refresh_ticks, function()
    manager.on_fast_tick()
    gui.on_fast_tick()
  end)
end

function M.initialize()
  manager.initialize()
end

return M
