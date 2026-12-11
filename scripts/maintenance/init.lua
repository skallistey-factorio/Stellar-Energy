local manager = require("scripts.maintenance.manager")
local gui = require("scripts.maintenance.gui")
local M = {}
function M.register()
  manager.register()
  gui.register()
end
function M.initialize()
  manager.initialize()
end
return M
