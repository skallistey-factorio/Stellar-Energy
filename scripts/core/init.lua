local diagnostics = require("scripts.plasma.diagnostics")
local hard_mode = require("scripts.plasma.hard_mode")
local plasma_gui = require("scripts.gui.plasma_gui")
local reactor_visuals = require("scripts.reactor.visuals")

-- Event handlers and remote interfaces must be registered while control.lua
-- is loaded. on_init does not run when an existing save is loaded.
diagnostics.register()
hard_mode.register()
plasma_gui.register()
reactor_visuals.register()

local function initialize_storage()
  storage.stellar_energy_gui = storage.stellar_energy_gui or {}
  storage.stellar_energy_reactor_visuals =
    storage.stellar_energy_reactor_visuals or {}
  storage.stellar_energy_hard_mode = storage.stellar_energy_hard_mode or {}
  hard_mode.rebuild()
end

script.on_init(function()
  initialize_storage()
  reactor_visuals.rebuild()
end)

script.on_configuration_changed(function()
  initialize_storage()
  reactor_visuals.rebuild()
end)
