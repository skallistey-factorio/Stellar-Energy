-- ============================================================
-- STELLAR ENERGY - PERMANENT STELLAR ORBIT STATION
-- Factorio 2.1 + Space Age
-- ============================================================
-- A normal Space Age platform becomes the permanent Stellar Station when
-- the player builds the Stellar Station Core on it at Stellar Orbit.
-- The vanilla hub is deliberately retained for construction and logistics.
-- ============================================================

local M = {}

local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local CORE_NAME = "stellar-station-core"
local SCAN_INTERVAL = 60

local function is_at_stellar_orbit(platform)
  local location = platform and platform.valid and platform.space_location
  return location and location.name == ORBIT_NAME
end

local function expose_station(platform)
  if not platform or not platform.valid then return end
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
    if stored and stored.valid and stored.name == STATION_NAME
      and is_at_stellar_orbit(stored) and stored.hub and stored.hub.valid then
      return stored
    end
  end

  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.name == STATION_NAME
      and is_at_stellar_orbit(platform)
      and platform.hub and platform.hub.valid then
      storage.stellar_energy_station[force.index] = platform.index
      return platform
    end
  end

  storage.stellar_energy_station[force.index] = nil
  return nil
end

local function find_station_core(platform)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local entities = surface.find_entities_filtered{name = CORE_NAME, limit = 1}
  return entities and entities[1] or nil
end

local function activate_station(platform)
  if not platform or not platform.valid or not is_at_stellar_orbit(platform) then
    return false
  end

  local hub = platform.hub
  if not hub or not hub.valid then
    log("Stellar Energy: station core found on a platform without a valid hub; conversion skipped.")
    return false
  end

  local existing = find_station(platform.force)
  if existing and existing.index ~= platform.index then return false end

  platform.name = STATION_NAME
  platform.paused = true
  storage.stellar_energy_station[platform.force.index] = platform.index
  expose_station(platform)

  game.print({"stellar-energy.station-created", platform.name},
    {r = 0.35, g = 0.9, b = 1})
  return true
end

local function try_activate_from_core(platform)
  if not platform or not platform.valid or not is_at_stellar_orbit(platform) then
    return false
  end
  if find_station(platform.force) then return false end
  if find_station_core(platform) then return activate_station(platform) end
  return false
end

local function on_space_platform_built_entity(event)
  local entity = event.entity
  if entity and entity.valid and entity.name == CORE_NAME then
    try_activate_from_core(event.platform)
  end
end

function M.refresh_all()
  storage.stellar_energy_station = storage.stellar_energy_station or {}
  for _, force in pairs(game.forces) do
    local station = find_station(force)
    if station then
      station.paused = true
      expose_station(station)
    else
      for _, platform in pairs(force.platforms) do
        if is_at_stellar_orbit(platform) then
          if platform.name == STATION_NAME and (not platform.hub or not platform.hub.valid) then
            -- Old releases created a separate hub-less platform. Keep it visible
            -- for save compatibility, but do not mistake it for the new station.
            platform.name = "Stellar Station (legacy)"
          end
          if platform.name == STATION_NAME and platform.hub and platform.hub.valid then
            storage.stellar_energy_station[force.index] = platform.index
            platform.paused = true
            expose_station(platform)
            break
          end
          if try_activate_from_core(platform) then break end
        end
      end
    end
  end
end

function M.register()
  script.on_event(defines.events.on_space_platform_built_entity,
    on_space_platform_built_entity)

  -- Also catches a core built before the platform reaches Stellar Orbit,
  -- or a save loaded after the core was already placed.
  script.on_nth_tick(SCAN_INTERVAL, function()
    for _, force in pairs(game.forces) do
      if not find_station(force) then
        for _, platform in pairs(force.platforms) do
          if try_activate_from_core(platform) then break end
        end
      end
    end
  end)
end

return M
