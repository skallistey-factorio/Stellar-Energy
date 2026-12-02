-- ============================================================
-- STELLAR ENERGY - PERMANENT STELLAR ORBIT STATION
-- Factorio 2.1 + Space Age
-- ============================================================

local M = {}

local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local KIT_NAME = "stellar-station-construction-kit"
local STARTER_PACK_NAME = "space-platform-starter-pack"
local HUB_INVENTORY = defines.inventory.hub_main
local STATION_CARGO_PORT = "stellar-station-cargo-port"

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
    if stored and stored.valid and stored.name == STATION_NAME then
      return stored
    end
  end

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

local function ensure_station_cargo_port(station)
  if not station or not station.valid then return nil end
  local surface = station.surface
  if not surface or not surface.valid then return nil end

  local existing = surface.find_entities_filtered{
    name = STATION_CARGO_PORT,
    limit = 1
  }
  if existing[1] then return existing[1] end

  -- The first port is spawned by the mod itself. This avoids the bootstrap
  -- deadlock where a hub-less station has no way to receive its first item.
  local offsets = {
    {x = 2, y = 0}, {x = -2, y = 0},
    {x = 0, y = 2}, {x = 0, y = -2},
    {x = 2, y = 2}, {x = -2, y = 2},
    {x = 2, y = -2}, {x = -2, y = -2},
    {x = 4, y = 0}, {x = 0, y = 4}
  }

  for _, offset in ipairs(offsets) do
    local position = {x = offset.x, y = offset.y}
    if surface.can_place_entity{
      name = STATION_CARGO_PORT,
      position = position,
      force = station.force
    } then
      return surface.create_entity{
        name = STATION_CARGO_PORT,
        position = position,
        force = station.force,
        create_build_effect_smoke = false
      }
    end
  end

  log("Stellar Energy: could not place the initial Stellar Station cargo port.")
  return nil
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

  storage.stellar_energy_station[force.index] = station.index
  station.paused = true
  expose_station(station)

  -- Script-destroying the hub preserves the platform. The cargo port is
  -- installed immediately afterwards, before the station is announced.
  hub.destroy()
  if hub.valid then
    storage.stellar_energy_station[force.index] = nil
    station.destroy()
    return nil, "hub_destruction_failed"
  end

  expose_station(station)
  if not ensure_station_cargo_port(station) then
    log("Stellar Energy: station created, but its initial cargo port could not be placed.")
  end
  return station
end

local function try_build_station_from_platform(platform)
  if not platform or not platform.valid or not is_at_stellar_orbit(platform) then
    return
  end

  local force = platform.force
  if find_station(force) then return end

  local hub = platform.hub
  if not hub or not hub.valid then return end

  local inventory = hub.get_inventory(HUB_INVENTORY)
  if not inventory or not inventory.valid
    or inventory.get_item_count(KIT_NAME) < 1 then
    return
  end

  local removed = inventory.remove{name = KIT_NAME, count = 1}
  if removed ~= 1 then return end

  local station = create_permanent_station(force)
  if not station then
    inventory.insert{name = KIT_NAME, count = 1}
    return
  end

  game.print({"stellar-energy.station-created", station.name},
    {r = 0.35, g = 0.9, b = 1})
end

function M.refresh_all()
  storage.stellar_energy_station = storage.stellar_energy_station or {}
  for _, force in pairs(game.forces) do
    local station = find_station(force)
    if station then
      expose_station(station)
      station.paused = true
      ensure_station_cargo_port(station)
    end
  end
end

function M.register()
  script.on_nth_tick(60, function()
    for _, force in pairs(game.forces) do
      if not find_station(force) then
        for _, platform in pairs(force.platforms) do
          if is_at_stellar_orbit(platform) then
            try_build_station_from_platform(platform)
            if find_station(force) then break end
          end
        end
      else
        local station = find_station(force)
        if station then ensure_station_cargo_port(station) end
      end
    end
  end)
end

return M
