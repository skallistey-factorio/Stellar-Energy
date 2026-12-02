local diagnostics = require("scripts.plasma.diagnostics")
local hard_mode = require("scripts.plasma.hard_mode")
local plasma_gui = require("scripts.gui.plasma_gui")
local reactor_visuals = require("scripts.reactor.visuals")
local platform_visibility = require("scripts.stellar.platform_visibility")
local station_builder = require("scripts.stellar.station_builder")
local docking = require("scripts.stellar.docking")

-- Event handlers and remote interfaces must be registered while control.lua
-- is loaded. on_init does not run when an existing save is loaded.
diagnostics.register()
hard_mode.register()
plasma_gui.register()
reactor_visuals.register()
platform_visibility.register()
station_builder.register()
docking.register()

-- Keep Stellar Orbit available in existing saves where the standard
-- space-platform technology was researched before Stellar Energy added its
-- unlock-space-location effect.
local function unlock_stellar_orbit_for_researched_forces()
  for _, force in pairs(game.forces) do
    local platform_technology = force.technologies["space-platform"]

    if platform_technology and platform_technology.researched then
      if not force.is_space_location_unlocked("stellar-orbit") then
        force.unlock_space_location("stellar-orbit")
      end

      -- Existing saves may already have researched Space Platform before
      -- this recipe was added to that technology's effects.
      local station_recipe = force.recipes["stellar-station-construction-kit"]
      if station_recipe then
        station_recipe.enabled = true
      end
    end
  end
end

local function initialize_storage()
  storage.stellar_energy_gui = storage.stellar_energy_gui or {}
  storage.stellar_energy_reactor_visuals =
    storage.stellar_energy_reactor_visuals or {}
  storage.stellar_energy_hard_mode = storage.stellar_energy_hard_mode or {}
  storage.stellar_energy_station = storage.stellar_energy_station or {}
  storage.stellar_energy_docking = storage.stellar_energy_docking or {}
  hard_mode.rebuild()
  docking.refresh_all()
end

script.on_init(function()
  initialize_storage()
  reactor_visuals.rebuild()
  unlock_stellar_orbit_for_researched_forces()
  platform_visibility.refresh_all()
  station_builder.refresh_all()
end)

script.on_configuration_changed(function()
  initialize_storage()
  reactor_visuals.rebuild()
  unlock_stellar_orbit_for_researched_forces()
  platform_visibility.refresh_all()
  station_builder.refresh_all()
end)
