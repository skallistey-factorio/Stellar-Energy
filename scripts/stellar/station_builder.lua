-- STELLAR ENERGY - PERMANENT STELLAR ORBIT STATION
-- The visiting platform only delivers the kit. The script creates a SEPARATE
-- Stellar Station platform at Stellar Orbit. Its vanilla hub remains until
-- the player builds the Station Core, which then replaces the hub.

local M = {}
local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local KIT_NAME = "stellar-station-construction-kit"
local STARTER_PACK_NAME = "space-platform-starter-pack"
local CORE_NAME = "stellar-station-core"
local HUB_INVENTORY = defines.inventory.hub_main
local SCAN_INTERVAL = 60

local function is_at_stellar_orbit(platform)
  local location = platform and platform.valid and platform.space_location
  return location and location.name == ORBIT_NAME
end

local function expose_station(platform)
  if not platform or not platform.valid then return end
  platform.hidden = false
  local surface = platform.surface
  if surface and surface.valid then platform.force.set_surface_hidden(surface, false) end
end

local function find_station(force)
  -- Only platforms created by this kit workflow are recognized as the
  -- permanent station. This prevents a platform renamed by the previous
  -- experimental core-conversion logic from being mistaken for the station.
  local station_index = storage.stellar_energy_station_created[force.index]
  if not station_index then return nil end
  local station = force.platforms[station_index]
  if station and station.valid and station.name == STATION_NAME
    and is_at_stellar_orbit(station) then
    return station
  end
  storage.stellar_energy_station_created[force.index] = nil
  storage.stellar_energy_station[force.index] = nil
  return nil
end

local function find_station_core(platform)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local entities = surface.find_entities_filtered{name = CORE_NAME, limit = 1}
  return entities and entities[1] or nil
end

local function finalize_station(platform, core)
  if not platform or not platform.valid or platform.name ~= STATION_NAME or not is_at_stellar_orbit(platform) then return false end
  if not core or not core.valid or core.name ~= CORE_NAME then return false end
  local hub = platform.hub
  if not hub or not hub.valid then return false end
  local hub_position = {x = hub.position.x, y = hub.position.y}

  -- The vanilla hub is removed ONLY after the player builds the Station Core.
  hub.destroy()
  if hub.valid then
    log("Stellar Energy: failed to remove the vanilla hub during station conversion.")
    return false
  end

  -- The player-built core takes the exact position formerly occupied by the hub.
  if not core.teleport(hub_position) then
    log("Stellar Energy: hub removed, but Station Core could not be moved to the hub position.")
    game.print({"stellar-energy.station-core-move-failed"})
    return false
  end

  platform.paused = true
  storage.stellar_energy_station[platform.force.index] = platform.index
  expose_station(platform)
  game.print({"stellar-energy.station-finalized", platform.name}, {r = 0.35, g = 0.9, b = 1})
  return true
end

local function try_finalize_station(platform)
  if not platform or not platform.valid or platform.name ~= STATION_NAME or not is_at_stellar_orbit(platform) then return false end
  local core = find_station_core(platform)
  if not core then return false end
  return finalize_station(platform, core)
end

local function create_permanent_station(force)
  local create_ok, station_or_error = pcall(function()
    return force.create_space_platform{
      name = STATION_NAME,
      planet = "nauvis",
      starter_pack = STARTER_PACK_NAME
    }
  end)
  if not create_ok then
    log("Stellar Energy: failed to create the station platform: " .. tostring(station_or_error))
    return nil
  end

  local station = station_or_error
  if not station or not station.valid then return nil end
  local hub = station.apply_starter_pack(true) or station.hub
  if not hub or not hub.valid then station.destroy(); return nil end

  local location_ok, location_error = pcall(function() station.space_location = ORBIT_NAME end)
  if not location_ok then
    station.destroy()
    log("Stellar Energy: failed to move the new station to Stellar Orbit: " .. tostring(location_error))
    return nil
  end

  -- Preserve the vanilla hub. It is replaced only when the Station Core is built.
  station.paused = true
  storage.stellar_energy_station[force.index] = station.index
  storage.stellar_energy_station_created[force.index] = station.index
  expose_station(station)
  return station
end

local function try_build_station_from_platform(platform)
  if not platform or not platform.valid or not is_at_stellar_orbit(platform) then return end
  local force = platform.force
  if find_station(force) then return end
  local hub = platform.hub
  if not hub or not hub.valid then return end
  local inventory = hub.get_inventory(HUB_INVENTORY)
  if not inventory or not inventory.valid or inventory.get_item_count(KIT_NAME) < 1 then return end

  local removed = inventory.remove{name = KIT_NAME, count = 1}
  if removed ~= 1 then return end
  local station = create_permanent_station(force)
  if not station then inventory.insert{name = KIT_NAME, count = 1}; return end
  game.print({"stellar-energy.station-created", station.name}, {r = 0.35, g = 0.9, b = 1})
end

function M.refresh_all()
  storage.stellar_energy_station = storage.stellar_energy_station or {}
  storage.stellar_energy_station_created = storage.stellar_energy_station_created or {}
  for _, force in pairs(game.forces) do
    -- Migrate platforms renamed by the previous experimental implementation.
    -- They were carriers, not independently created Stellar Stations.
    local known_station = storage.stellar_energy_station_created[force.index]
    for _, platform in pairs(force.platforms) do
      if platform.valid and platform.name == STATION_NAME
        and platform.index ~= known_station then
        platform.name = "Stellar Station (legacy carrier)"
      end
    end
    local station = find_station(force)
    if station then
      station.paused = true
      expose_station(station)
      try_finalize_station(station)
    end
  end
end

function M.register()
  script.on_event(defines.events.on_space_platform_built_entity, function(event)
    local entity = event.entity
    if entity and entity.valid and entity.name == CORE_NAME then try_finalize_station(event.platform) end
  end)

  script.on_nth_tick(SCAN_INTERVAL, function()
    for _, force in pairs(game.forces) do
      local station = find_station(force)
      if station then
        try_finalize_station(station)
      else
        for _, platform in pairs(force.platforms) do
          if is_at_stellar_orbit(platform) then
            try_build_station_from_platform(platform)
            if find_station(force) then break end
          end
        end
      end
    end
  end)
end

return M
