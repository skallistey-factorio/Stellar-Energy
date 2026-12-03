-- ============================================================
-- STELLAR ENERGY - DOCKING HANDSHAKE
-- Factorio 2.1 + Space Age
-- ============================================================
-- Matching docking clamps lock a visiting Space Age platform at Stellar
-- Orbit. Item transfer is handled by vanilla platform logistics.
-- ============================================================

local M = {}
local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local STATION_CORE = "stellar-station-core-hub"
local STATION_CLAMP = "stellar-station-docking-clamp"
local SHIP_CLAMP = "stellar-ship-docking-clamp"
local SCAN_INTERVAL = 30

local function platform_at_orbit(platform)
  if not platform or not platform.valid then return false end
  local location = platform.space_location
  return location and location.name == ORBIT_NAME
end

local function find_entity(platform, name)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local found = surface.find_entities_filtered{name = name, limit = 1}
  return found and found[1] or nil
end

local function find_station(force)
  for _, platform in pairs(force.platforms) do
    local hub = platform.valid and platform.hub
    if platform.valid and platform.name == STATION_NAME
      and platform_at_orbit(platform)
      and hub and hub.valid and hub.name == STATION_CORE
      and find_entity(platform, STATION_CORE) then
      return platform
    end
  end
end

local function find_platform_clamp(force, station)
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.index ~= station.index
      and platform.hub and platform.hub.valid and platform_at_orbit(platform)
      and (platform.state == defines.space_platform_state.waiting_at_station
        or platform.state == defines.space_platform_state.paused) then
      local clamp = find_entity(platform, SHIP_CLAMP)
      if clamp then return platform, clamp end
    end
  end
end

local function release_dock(force, ship_index, dock, announce)
  local ship = force.platforms[ship_index]
  if ship and ship.valid then
    if not dock.was_paused then ship.paused = false end
    ship.hidden = dock.was_hidden or false
    local surface = ship.surface
    if surface and surface.valid then force.set_surface_hidden(surface, dock.surface_was_hidden or false) end
  end
  storage.stellar_energy_docking[force.index][ship_index] = nil
  if announce then game.print({"stellar-energy.docking-released", ship and ship.name or tostring(ship_index)}) end
end

local function validate_existing_docks(force)
  local docks = storage.stellar_energy_docking[force.index]
  for ship_index, dock in pairs(docks) do
    local station = force.platforms[dock.station_index]
    local ship = force.platforms[ship_index]
    local station_clamp = station and station.valid and find_entity(station, STATION_CLAMP)
    local ship_clamp = ship and ship.valid and find_entity(ship, SHIP_CLAMP)
    if not station_clamp or not ship_clamp or not platform_at_orbit(station) or not platform_at_orbit(ship) then
      release_dock(force, ship_index, dock, true)
    end
  end
end

local function try_dock(force)
  local docks = storage.stellar_energy_docking[force.index]
  if next(docks) then return end
  local station = find_station(force)
  if not station or not find_entity(station, STATION_CLAMP) then return end
  local ship = find_platform_clamp(force, station)
  if not ship then return end

  local was_paused = ship.paused
  local was_hidden = ship.hidden
  local surface_was_hidden = force.get_surface_hidden(ship.surface)
  ship.paused = true
  ship.hidden = true
  force.set_surface_hidden(ship.surface, true)
  docks[ship.index] = {
    station_index = station.index,
    was_paused = was_paused,
    was_hidden = was_hidden,
    surface_was_hidden = surface_was_hidden,
    docked_tick = game.tick
  }
  game.print({"stellar-energy.docking-locked", ship.name, station.name}, {r = 0.35, g = 0.9, b = 1})
end

local function scan_all()
  for _, force in pairs(game.forces) do
    storage.stellar_energy_docking[force.index] = storage.stellar_energy_docking[force.index] or {}
    validate_existing_docks(force)
    try_dock(force)
  end
end

function M.refresh_all()
  storage.stellar_energy_docking = storage.stellar_energy_docking or {}
  for _, force in pairs(game.forces) do
    storage.stellar_energy_docking[force.index] = storage.stellar_energy_docking[force.index] or {}
  end
end

function M.register()
  script.on_nth_tick(SCAN_INTERVAL, scan_all)
end

return M
