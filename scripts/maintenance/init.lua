local common = require("config.maintenance.common")
local manager = require("scripts.maintenance.manager")
local gui = require("scripts.maintenance.gui")

local M = {}

function M.register()
  manager.register()
  gui.register()

  -- Active repair jobs and visible maintenance panels are refreshed here.
  -- Building-state scans and repair scheduling stay on the separate 53-tick
  -- manager handler; GUI refreshes must not repeat inventory scheduling.
  script.on_nth_tick(common.gui_refresh_ticks, function()
    manager.on_fast_tick()
    gui.on_fast_tick()
  end)
end

function M.initialize()
  manager.initialize()
end

return M
