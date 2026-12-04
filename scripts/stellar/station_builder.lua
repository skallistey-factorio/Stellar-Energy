-- STELLAR ENERGY - PERMANENT STELLAR ORBIT STATION
-- The visiting platform only delivers the kit. The script creates a SEPARATE
-- Stellar Station platform at Stellar Orbit. Its vanilla hub remains until
-- the player places the Station Core marker; that marker is replaced by a
-- dedicated Space Age hub entity using the stellar-station-core-hub prototype.

local M = {}
local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local KIT_NAME = "stellar-station-construction-kit"
local STARTER_PACK_NAME = "space-platform-starter-pack"
local CORE_NAME = "stellar-station-core-hub"
local CORE_PLACEMENT_NAME = "stellar-station-core"
local VANILLA_HUB_NAME = "space-platform-hub"
local CORE_ITEM_NAME = "stellar-station-core"
local HUB_INVENTORY = defines.inventory.hub_main
-- Keep this interval distinct from docking.lua, which also schedules a
-- periodic scan. Factorio permits only one on_nth_tick handler per interval.
local SCAN_INTERVAL = 61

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

local function find_platform_by_index(force, platform_index)
  if not platform_index then return nil end

  -- LuaForce.platforms is an array of platform objects. Its array position
  -- is not guaranteed to equal LuaSpacePlatform.index, especially after a
  -- platform has been deleted and another one has been created.
  for _, platform in pairs(force.platforms) do
    if platform and platform.valid and platform.index == platform_index then
      return platform
    end
  end
  return nil
end

local function find_station(force)
  -- Only platforms created by this kit workflow are recognized as the
  -- permanent station. Do not use force.platforms[platform.index]: the
  -- platforms property is an array, not an index-keyed lookup table.
  local station_index = storage.stellar_energy_station_created[force.index]
  if not station_index then return nil end

  local station = find_platform_by_index(force, station_index)
  if station and station.scheduled_for_deletion == 0
    and station.name == STATION_NAME and is_at_stellar_orbit(station) then
    return station
  end

  storage.stellar_energy_station_created[force.index] = nil
  storage.stellar_energy_station[force.index] = nil
  return nil
end

local function is_permanent_station(platform)
  return platform and platform.valid
    and platform.name == STATION_NAME
    and is_at_stellar_orbit(platform)
    and storage.stellar_energy_station_created[platform.force.index] == platform.index
end

local function find_entity(platform, name)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local entities = surface.find_entities_filtered{name = name, limit = 1}
  return entities and entities[1] or nil
end

local function find_station_core(platform)
  local hub = platform and platform.valid and platform.hub
  if hub and hub.valid and hub.name == CORE_NAME then return hub end
  return find_entity(platform, CORE_NAME)
end

local function find_core_placement(platform)
  return find_entity(platform, CORE_PLACEMENT_NAME)
end

local function find_vanilla_hub(platform)
  local hub = platform and platform.valid and platform.hub
  if hub and hub.valid and hub.name == VANILLA_HUB_NAME then return hub end
  return find_entity(platform, VANILLA_HUB_NAME)
end

local function move_inventory_to_temporary(hub)
  local source = hub and hub.valid and hub.get_inventory(HUB_INVENTORY)
  if not source or not source.valid then return nil end

  local temporary = game.create_inventory(#source)
  if not temporary or not temporary.valid then return nil end

  -- Move complete LuaItemStacks, preserving quality, tags, spoilage and
  -- special item data. If any transfer fails, put everything back.
  for i = 1, #source do
    if source[i].valid_for_read and not temporary[i].transfer_stack(source[i]) then
      for j = 1, #temporary do
        if temporary[j].valid_for_read then source[j].transfer_stack(temporary[j]) end
      end
      temporary.destroy()
      return nil
    end
  end
  return temporary
end

local function restore_temporary_inventory(temporary, entity, surface, position, force)
  if not temporary or not temporary.valid then return end

  local destination = entity and entity.valid and entity.get_inventory(HUB_INVENTORY)
  if destination and destination.valid then
    for i = 1, #temporary do
      if temporary[i].valid_for_read then
        local empty = destination.find_empty_stack()
        if empty then empty.transfer_stack(temporary[i]) end
      end
    end
  end

  -- This is only a fallback for inventories larger than the new hub can hold.
  -- Items are spilled rather than silently deleted.
  if not temporary.is_empty() then
    surface.spill_inventory{
      position = position,
      inventory = temporary,
      force = force,
      enable_looted = true
    }
  end
  temporary.destroy()
end

local function return_core_item(platform, position)
  local hub = platform and platform.valid and platform.hub
  local inventory = hub and hub.valid and hub.get_inventory(HUB_INVENTORY)
  local inserted = 0
  if inventory and inventory.valid then
    inserted = inventory.insert{name = CORE_ITEM_NAME, count = 1}
  end
  if inserted < 1 and platform and platform.valid then
    platform.surface.spill_item_stack{
      position = position,
      stack = {name = CORE_ITEM_NAME, count = 1},
      force = platform.force,
      enable_looted = true
    }
  end
end

local function create_hub_entity(surface, name, position, direction, force)
  local ok, entity_or_error = pcall(function()
    return surface.create_entity{
      name = name,
      position = position,
      direction = direction,
      force = force,
      create_build_effect_smoke = false
    }
  end)
  if not ok then
    log("Stellar Energy: failed to create " .. name .. ": " .. tostring(entity_or_error))
    return nil
  end
  return entity_or_error
end

local function finalize_station(platform, placement)
  if not is_permanent_station(platform) then return false end
  if not placement or not placement.valid or placement.name ~= CORE_PLACEMENT_NAME then return false end

  local placement_position = {x = placement.position.x, y = placement.position.y}
  local existing_core = find_station_core(platform)
  if existing_core then
    placement.destroy()
    return_core_item(platform, placement_position)
    storage.stellar_energy_station[platform.force.index] = platform.index
    return true
  end

  local hub = find_vanilla_hub(platform)
  local surface = platform.surface
  -- If an older save already has the former simple-entity core in the hub
  -- position, the marker itself supplies the replacement position.
  local hub_position = hub
    and {x = hub.position.x, y = hub.position.y}
    or {x = placement.position.x, y = placement.position.y}
  local hub_direction = hub and hub.direction or defines.direction.north
  local temporary = nil

  if hub then
    temporary = move_inventory_to_temporary(hub)
    if not temporary then
      log("Stellar Energy: could not safely preserve the vanilla hub inventory; conversion cancelled.")
      return false
    end

    -- Ordinary platform hubs are never processed by this function.
    hub.destroy()
    if hub.valid then
      restore_temporary_inventory(temporary, hub, surface, hub_position, platform.force)
      log("Stellar Energy: failed to remove the vanilla hub; conversion cancelled.")
      return false
    end
  end

  -- Remove the 1x1 marker before creating the full-size 8x8 hub. This also
  -- migrates saves where the old marker was already sitting at the hub center.
  placement.destroy()

  local core = create_hub_entity(surface, CORE_NAME, hub_position, hub_direction, platform.force)
  if not core or not core.valid then
    -- Roll back to a standard hub if creation of the dedicated prototype fails.
    local restored_hub = create_hub_entity(surface, VANILLA_HUB_NAME, hub_position, hub_direction, platform.force)
    restore_temporary_inventory(temporary, restored_hub, surface, hub_position, platform.force)
    return_core_item(platform, placement_position)
    game.print({"stellar-energy.station-core-create-failed"})
    return false
  end

  restore_temporary_inventory(temporary, core, surface, hub_position, platform.force)

  platform.paused = true
  storage.stellar_energy_station[platform.force.index] = platform.index
  expose_station(platform)

  if not platform.hub or not platform.hub.valid or platform.hub.name ~= CORE_NAME then
    log("Stellar Energy: dedicated core was created, but LuaSpacePlatform.hub does not resolve to it.")
  end

  game.print({"stellar-energy.station-finalized", platform.name}, {r = 0.35, g = 0.9, b = 1})
  return true
end

local function try_finalize_station(platform)
  if not is_permanent_station(platform) then return false end
  local placement = find_core_placement(platform)
  if not placement then return false end
  return finalize_station(platform, placement)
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

  -- Preserve the vanilla hub. It is replaced only when the core marker is built.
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

-- Permanently delete the dedicated station. Docked ships must be released
-- first so their hidden source platforms are never stranded or lost.
function M.delete_station(platform)
  if not is_permanent_station(platform) then
    return false, {"stellar-energy.station-delete-failed"}
  end

  local state = storage.stellar_energy_docking or {}
  state.nodes_by_unit = state.nodes_by_unit or {}
  state.nodes_by_id = state.nodes_by_id or {}
  state.reservations = state.reservations or {}
  for _, dock in pairs(state.docks or {}) do
    if dock.station_platform_index == platform.index then
      return false, {"stellar-energy.station-delete-docked"}
    end
  end

  local surface = platform.surface
  if surface and surface.valid then
    for _, blocker in pairs(surface.find_entities_filtered{
      name = "stellar-docking-reservation-blocker"
    }) do
      if blocker.valid then blocker.destroy() end
    end

    for _, reservation in pairs(state.reservations or {}) do
      if reservation.surface_index == surface.index then
        for _, render_id in pairs(reservation.tile_render_ids or {}) do
          pcall(function() rendering.destroy(render_id) end)
        end
      end
    end

    for unit_number, entry in pairs(state.nodes_by_unit or {}) do
      if entry.entity and entry.entity.valid and entry.entity.surface == surface then
        if entry.direction_render_id then
          pcall(function() rendering.destroy(entry.direction_render_id) end)
        end
        state.nodes_by_id[entry.id] = nil
        state.nodes_by_unit[unit_number] = nil
        state.reservations[unit_number] = nil
        for _, other in pairs(state.nodes_by_unit or {}) do
          if other.target_id == entry.id then
            other.target_id = nil
            other.reservation = nil
          end
        end
      end
    end
  end

  storage.stellar_energy_station[platform.force.index] = nil
  storage.stellar_energy_station_created[platform.force.index] = nil

  local ok, err = pcall(function() platform.destroy() end)
  if not ok then
    log("Stellar Energy: failed to schedule Stellar Station deletion: " .. tostring(err))
    return false, {"stellar-energy.station-delete-failed"}
  end

  return true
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
        and platform.scheduled_for_deletion == 0
        and platform.index ~= known_station then
        platform.name = "Stellar Station (legacy carrier)"
      end
    end

    local station = find_station(force)
    if station then
      station.paused = true
      expose_station(station)
      local core = find_station_core(station)
      if core then
        storage.stellar_energy_station[force.index] = station.index
      else
        try_finalize_station(station)
      end
    end
  end
end

function M.register()
  script.on_event(defines.events.on_space_platform_built_entity, function(event)
    local entity = event.entity
    if not entity or not entity.valid or entity.name ~= CORE_PLACEMENT_NAME then return end

    if is_permanent_station(event.platform) then
      try_finalize_station(event.platform)
    else
      local position = {x = entity.position.x, y = entity.position.y}
      entity.destroy()
      return_core_item(event.platform, position)
    end
  end)

  script.on_nth_tick(SCAN_INTERVAL, function()
    for _, force in pairs(game.forces) do
      local station = find_station(force)
      if station then
        station.paused = true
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
