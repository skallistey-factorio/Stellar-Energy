-- ============================================================
-- STELLAR ENERGY - PERMANENT STELLAR ORBIT STATION
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- A normal platform delivers one Stellar Station Construction Kit to
-- Stellar Orbit. The mod creates a second, independent Space Age platform
-- using Nauvis as the required creation planet, then moves its parked
-- location to Stellar Orbit through LuaSpacePlatform.space_location.
-- It applies the starter pack and destroys its hub through the script API.
-- Script-destroying the hub does not delete the platform.
--
-- This is deliberately only the station-creation milestone. Ship docking,
-- surface cloning and construction-material transfer are separate stages.
-- ============================================================

local M = {}

local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local KIT_NAME = "stellar-station-construction-kit"
local STARTER_PACK_NAME = "space-platform-starter-pack"
local HUB_INVENTORY = defines.inventory.hub_main

local function is_at_stellar_orbit(platform)
  local location = platform and platform.valid and platform.space_location
  return location and location.name == ORBIT_NAME
end

local function expose_station(platform)
  if not platform or not platform.valid then
    return
  end

  platform.hidden = false

  local surface = platform.surface
  if surface and surface.valid then
    platform.force.set_surface_hidden(surface, false)
  end
end

local function find_station(force)
  local stored_index = storage.stellar_energy_station[force.index]
  if stored_index then
    local stored = force.platforms[stored_index]
    if stored and stored.valid and stored.name == STATION_NAME then
      return stored
    end
  end

  -- Recover the station if storage was absent or migrated from an earlier
  -- development build, without creating a duplicate.
  for _, platform in pairs(force.platforms) do
    if platform.valid
      and platform.name == STATION_NAME
      and is_at_stellar_orbit(platform)
      and not platform.hub then
      storage.stellar_energy_station[force.index] = platform.index
      return platform
    end
  end

  storage.stellar_energy_station[force.index] = nil
  return nil
end

local function create_permanent_station(force)
  -- LuaForce.create_space_platform requires its "planet" argument to be
  -- an actual planet. Stellar Orbit is intentionally a space-location, not
  -- a planet, so create the platform on Nauvis and then set its parked
  -- location to Stellar Orbit (LuaSpacePlatform.space_location is writable).
  local create_ok, station_or_error = pcall(function()
    return force.create_space_platform{
      name = STATION_NAME,
      planet = "nauvis",
      starter_pack = STARTER_PACK_NAME
    }
  end)

  if not create_ok then
    log("Stellar Energy: failed to create the station platform: "
      .. tostring(station_or_error))
    return nil, "create_space_platform_failed"
  end

  local station = station_or_error
  if not station or not station.valid then
    return nil, "create_space_platform_failed"
  end

  local hub = station.apply_starter_pack(true) or station.hub
  if not hub or not hub.valid then
    station.destroy()
    return nil, "starter_pack_application_failed"
  end

  local location_ok, location_error = pcall(function()
    station.space_location = ORBIT_NAME
  end)

  if not location_ok then
    station.destroy()
    log("Stellar Energy: failed to move the new station to Stellar Orbit: "
      .. tostring(location_error))
    return nil, "stellar_orbit_assignment_failed"
  end

  -- Register before destroying the hub so a later scan cannot create a
  -- duplicate if the platform changes state during this tick.
  storage.stellar_energy_station[force.index] = station.index

  station.paused = true
  expose_station(station)

  -- Important: destroy() is called by the script. Do not damage or kill the
  -- hub; a hub that dies naturally causes the platform itself to be deleted.
  hub.destroy()

  if hub.valid then
    storage.stellar_energy_station[force.index] = nil
    station.destroy()
    return nil, "hub_destruction_failed"
  end

  expose_station(station)
  return station
end

local function try_build_station_from_platform(platform)
  if not platform or not platform.valid or not is_at_stellar_orbit(platform) then
    return
  end

  local force = platform.force
  if find_station(force) then
    return
  end

  local hub = platform.hub
  if not hub or not hub.valid then
    return
  end

  local inventory = hub.get_inventory(HUB_INVENTORY)
  if not inventory or not inventory.valid
    or inventory.get_item_count(KIT_NAME) < 1 then
    return
  end

  local removed = inventory.remove{name = KIT_NAME, count = 1}
  if removed ~= 1 then
    return
  end

  local station = create_permanent_station(force)
  if not station then
    -- Do not consume the kit if station creation fails.
    inventory.insert{name = KIT_NAME, count = 1}
    return
  end

  game.print({
    "stellar-energy.station-created",
    station.name
  }, {r = 0.35, g = 0.9, b = 1})
end

function M.refresh_all()
  storage.stellar_energy_station = storage.stellar_energy_station or {}

  for _, force in pairs(game.forces) do
    local station = find_station(force)
    if station then
      expose_station(station)
      station.paused = true
    end
  end
end

function M.register()
  -- Polling is intentional: the kit can arrive through platform requests,
  -- rockets, inserters or manual inventory transfer. Those paths do not all
  -- share one reliable item-insert event.
  script.on_nth_tick(60, function()
    for _, force in pairs(game.forces) do
      if not find_station(force) then
        for _, platform in pairs(force.platforms) do
          if is_at_stellar_orbit(platform) then
            try_build_station_from_platform(platform)
            if find_station(force) then
              break
            end
          end
        end
      end
    end
  end)
end

return M
