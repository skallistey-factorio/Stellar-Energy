local diagnostics = require("scripts.plasma.diagnostics")
local hard_mode = require("scripts.plasma.hard_mode")
local plasma_gui = require("scripts.gui.plasma_gui")
local station_hub_gui = require("scripts.gui.station_hub_gui")
local reactor_visuals = require("scripts.reactor.visuals")
local platform_visibility = require("scripts.stellar.platform_visibility")
local station_builder = require("scripts.stellar.station_builder")
local docking = require("scripts.stellar.docking")
local starlight_collector = require("scripts.stellar.starlight_collector")
local starlight_transfer = require("scripts.stellar.starlight_transfer")
local starlight_transmission = require("scripts.stellar.starlight_transmission")
local planetary_starlight_transmission = require("scripts.stellar.planetary_starlight_transmission")
local maintenance = require("scripts.maintenance.init")

diagnostics.register()
hard_mode.register()
plasma_gui.register()
station_hub_gui.register()
reactor_visuals.register()
platform_visibility.register()
station_builder.register()
docking.register()
starlight_collector.register()
starlight_transfer.register()
starlight_transmission.register()
planetary_starlight_transmission.register()
maintenance.register()

local function unlock_stellar_orbit_for_researched_forces()
  for _, force in pairs(game.forces) do
    local platform_technology = force.technologies["space-platform"]
    if platform_technology and platform_technology.researched then
      if not force.is_space_location_unlocked("stellar-orbit") then
        force.unlock_space_location("stellar-orbit")
      end
      for _, recipe_name in ipairs({"stellar-station-construction-kit", "stellar-station-core", "stellar-station-foundation", "stellar-starlight-collector", "stellar-starlight-processor", "stellar-concentrated-starlight-transmitter", "stellar-concentrated-starlight-receiver", "stellar-orbit-starlight-transmitter", "stellar-planet-starlight-receiver", "stellar-plasma-converter", "stellar-plasma", "stellar-plasma-generator"}) do
        local station_recipe = force.recipes[recipe_name]
        if station_recipe then station_recipe.enabled = true end
      end
    end
  end
end

local function initialize_storage()
  storage.stellar_energy_gui = storage.stellar_energy_gui or {}
  storage.stellar_energy_station_gui = storage.stellar_energy_station_gui or {}
  storage.stellar_energy_reactor_visuals = storage.stellar_energy_reactor_visuals or {}
  storage.stellar_energy_hard_mode = storage.stellar_energy_hard_mode or {}
  storage.stellar_energy_station = storage.stellar_energy_station or {}
  storage.stellar_energy_station_created = storage.stellar_energy_station_created or {}
  storage.stellar_energy_docking = storage.stellar_energy_docking or {}
  storage.stellar_energy_starlight_transmission =
      storage.stellar_energy_starlight_transmission or {links = {}, tooltip_ids = {}}
  storage.stellar_energy_transmitter_gui = storage.stellar_energy_transmitter_gui or {}
  hard_mode.rebuild()
  docking.refresh_all()
  starlight_transfer.refresh_all()
  maintenance.initialize()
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
