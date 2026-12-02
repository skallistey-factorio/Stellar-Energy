-- ============================================================
-- STELLAR ENERGY - FIRST DOCKING HANDSHAKE
-- ============================================================
-- This milestone detects a matching pair of docking clamps at Stellar
-- Orbit and pauses the ship platform. It intentionally does not yet clone
-- platform contents or reserve a footprint: those operations need their
-- own tested transfer/rollback implementation.
-- Mining either clamp releases the ship again.
-- ============================================================

local M = {}

local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local STATION_CLAMP = "stellar-station-docking-clamp"
local SHIP_CLAMP = "stellar-ship-docking-clamp"
local SCAN_INTERVAL = 60

local function platform_at_orbit(platform)
  if not platform or not platform.valid then return false end
  local location = platform.space_location
  return location and location.name == ORBIT_NAME
end

local function find_station(force)
  for _, platform in pairs(force.platforms) do
    if platform.valid
      and platform.name == STATION_NAME
      and platform_at_orbit(platform) then
      return platform
    end
  end
end

local function find_clamp(platform, name)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local found = surface.find_entities_filtered{name = name, limit = 1}
  return found and found[1] or nil
end

local function find_platform_clamp(force, station, name)
  for _, platform in pairs(force.platforms) do
    if platform.valid
      and platform.index ~= station.index
      and platform.hub
      and platform_at_orbit(platform)
      and (platform.state == defines.space_platform_state.waiting_at_station
        or platform.state == defines.space_platform_state.paused) then
      local clamp = find_clamp(platform, name)
      if clamp then return platform, clamp end
    end
  end
end

local function release_dock(force, ship_index, dock, announce)
  local ship = force.platforms[ship_index]
  if ship and ship.valid and not dock.was_paused then
    ship.paused = false
  end

  storage.stellar_energy_docking[force.index][ship_index] = nil

  if announce then
    game.print({"stellar-energy.docking-released", ship and ship.name or tostring(ship_index)})
  end
end

local function validate_existing_docks(force)
  local docks = storage.stellar_energy_docking[force.index]
  for ship_index, dock in pairs(docks) do
    local station = force.platforms[dock.station_index]
    local ship = force.platforms[ship_index]
    local station_clamp = station and station.valid and find_clamp(station, STATION_CLAMP)
    local ship_clamp = ship and ship.valid and find_clamp(ship, SHIP_CLAMP)

    if not station_clamp or not ship_clamp
      or not platform_at_orbit(station)
      or not platform_at_orbit(ship) then
      release_dock(force, ship_index, dock, true)
    end
  end
end

local function try_dock(force)
  local docks = storage.stellar_energy_docking[force.index]
  if next(docks) then return end

  local station = find_station(force)
  if not station then return end

  local station_clamp = find_clamp(station, STATION_CLAMP)
  if not station_clamp then return end

  local ship, ship_clamp = find_platform_clamp(force, station, SHIP_CLAMP)
  if not ship or not ship_clamp then return end

  local was_paused = ship.paused
  ship.paused = true

  docks[ship.index] = {
    station_index = station.index,
    was_paused = was_paused
  }

  game.print({
    "stellar-energy.docking-locked",
    ship.name,
    station.name
  }, {r = 0.35, g = 0.9, b = 1})
end

local function scan_all()
  for _, force in pairs(game.forces) do
    storage.stellar_energy_docking[force.index] =
      storage.stellar_energy_docking[force.index] or {}
    validate_existing_docks(force)
    try_dock(force)
  end
end

function M.refresh_all()
  storage.stellar_energy_docking = storage.stellar_energy_docking or {}
  for _, force in pairs(game.forces) do
    storage.stellar_energy_docking[force.index] =
      storage.stellar_energy_docking[force.index] or {}
  end
end

function M.register()
  script.on_nth_tick(SCAN_INTERVAL, scan_all)
end

return M
