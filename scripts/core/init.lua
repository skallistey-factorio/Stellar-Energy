local diagnostics = require("scripts.plasma.diagnostics")
local plasma_gui = require("scripts.gui.plasma_gui")

script.on_init(function()
  diagnostics.register()
  plasma_gui.register()
end)

script.on_configuration_changed(function()
  diagnostics.register()
  plasma_gui.register()
end)
