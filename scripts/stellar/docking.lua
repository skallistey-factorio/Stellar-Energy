-- ============================================================
-- STELLAR ENERGY - DOCKING HANDSHAKE AND STATION CARGO TRANSFER
-- Factorio 2.1 + Space Age
-- ============================================================
-- A ship and the permanent hub-less station remain separate engine
-- platforms. Matching clamps lock the ship in Stellar Orbit.
--
-- The ship cargo port is the player's outbound staging inventory. The
-- script creates genuine Space Age cargo pods from the ship hub, loads them
-- from that port, and sends them to the station surface. The station cargo
-- port is created automatically when the permanent station is built.
-- ============================================================

local M = {}

local ORBIT_NAME = "stellar-orbit"
local STATION_NAME = "Stellar Station"
local STATION_CLAMP = "stellar-station-docking-clamp"
local SHIP_CLAMP = "stellar-ship-docking-clamp"
local STATION_CARGO_PORT = "stellar-station-cargo-port"
local SHIP_CARGO_PORT = "stellar-ship-cargo-port"
-- Keep this distinct from station_builder.lua's 60-tick polling.
local SCAN_INTERVAL = 30
local MAX_STACKS_PER_POD = 20

local function platform_at_orbit(platform)
  if not platform or not platform.valid then return false end
  local location = platform.space_location
  return location and location.name == ORBIT_NAME
end

local function find_station(force)
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.name == STATION_NAME
      and platform_at_orbit(platform) then
      return platform
    end
  end
end

local function find_entity(platform, name)
  local surface = platform and platform.valid and platform.surface
  if not surface or not surface.valid then return nil end
  local found = surface.find_entities_filtered{name = name, limit = 1}
  return found and found[1] or nil
end

local function find_platform_clamp(force, station)
  for _, platform in pairs(force.platforms) do
    if platform.valid
      and platform.index ~= station.index
      and platform.hub
      and platform_at_orbit(platform)
      and (platform.state == defines.space_platform_state.waiting_at_station
        or platform.state == defines.space_platform_state.paused) then
      local clamp = find_entity(platform, SHIP_CLAMP)
      if clamp then return platform, clamp end
    end
  end
end

local function find_station_for_surface(surface)
  if not surface or not surface.valid then return nil end
  for _, force in pairs(game.forces) do
    local station = find_station(force)
    if station and station.surface and station.surface.index == surface.index then
      return station
    end
  end
end

local function transfer_container_contents(source_entity, destination_entity)
  if not source_entity or not source_entity.valid
    or not destination_entity or not destination_entity.valid then
    return 0
  end

  local source = source_entity.get_inventory(defines.inventory.chest)
  local destination = destination_entity.get_inventory(defines.inventory.chest)
  if not source or not source.valid or not destination or not destination.valid then
    return 0
  end

  return destination.transfer_from_inventory(source)
end

local function on_cargo_pod_delivered(event)
  local container = event.spawned_container
  if not container or not container.valid then return end

  local station = find_station_for_surface(container.surface)
  if not station then return end

  local port = find_entity(station, STATION_CARGO_PORT)
  if not port then
    game.print({"stellar-energy.cargo-port-missing"})
    return
  end

  local moved = transfer_container_contents(container, port)
  if moved > 0 then
    game.print({"stellar-energy.cargo-delivered", moved},
      {r = 0.35, g = 0.9, b = 1})
  end

  local remaining = container.get_inventory(defines.inventory.chest)
  if remaining and remaining.valid and remaining.is_empty() then
    container.destroy()
  elseif remaining and remaining.valid and not remaining.is_empty() then
    game.print({"stellar-energy.cargo-port-full"})
  end
end

local function send_one_cargo_pod(ship, station)
  if not ship or not ship.valid or not station or not station.valid then return end
  local hub = ship.hub
  if not hub or not hub.valid then return end

  local ship_port = find_entity(ship, SHIP_CARGO_PORT)
  local station_port = find_entity(station, STATION_CARGO_PORT)
  if not ship_port or not station_port then return end

  local source = ship_port.get_inventory(defines.inventory.chest)
  if not source or not source.valid or source.is_empty() then return end

  -- create_cargo_pod chooses a free output hatch on the real platform hub.
  local pod_ok, pod = pcall(function()
    return hub.create_cargo_pod{}
  end)
  if not pod_ok or not pod or not pod.valid then return end

  local cargo = pod.get_inventory(defines.inventory.cargo_unit)
  if not cargo or not cargo.valid then
    pod.destroy()
    return
  end

  local transferred = 0
  for i = 1, #source do
    local stack = source[i]
    if stack.valid_for_read then
      transferred = transferred + cargo.transfer_from_stack(stack)
      if #cargo >= MAX_STACKS_PER_POD then break end
    end
  end

  if transferred == 0 then
    pod.destroy()
    return
  end

  local destination = {
    type = defines.cargo_destination.surface,
    surface = station.surface,
    position = {
      x = station_port.position.x + 2,
      y = station_port.position.y
    },
    land_at_exact_position = false
  }

  local destination_ok, destination_error = pcall(function()
    pod.cargo_pod_destination = destination
  end)

  if not destination_ok then
    -- Roll back cargo to the source port if the pod cannot be launched.
    source.transfer_from_inventory(cargo)
    pod.destroy()
    log("Stellar Energy: cargo pod launch failed: " .. tostring(destination_error))
  end
end

local function release_dock(force, ship_index, dock, announce)
  local ship = force.platforms[ship_index]
  if ship and ship.valid then
    if not dock.was_paused then ship.paused = false end
    ship.hidden = dock.was_hidden or false
    local surface = ship.surface
    if surface and surface.valid then
      force.set_surface_hidden(surface, dock.surface_was_hidden or false)
    end
  end

  storage.stellar_energy_docking[force.index][ship_index] = nil
  if announce then
    game.print({"stellar-energy.docking-released",
      ship and ship.name or tostring(ship_index)})
  end
end

local function validate_existing_docks(force)
  local docks = storage.stellar_energy_docking[force.index]
  for ship_index, dock in pairs(docks) do
    local station = force.platforms[dock.station_index]
    local ship = force.platforms[ship_index]
    local station_clamp = station and station.valid
      and find_entity(station, STATION_CLAMP)
    local ship_clamp = ship and ship.valid and find_entity(ship, SHIP_CLAMP)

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

  local station_clamp = find_entity(station, STATION_CLAMP)
  if not station_clamp then return end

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

  game.print({"stellar-energy.docking-locked", ship.name, station.name},
    {r = 0.35, g = 0.9, b = 1})
end

local function scan_all()
  for _, force in pairs(game.forces) do
    storage.stellar_energy_docking[force.index] =
      storage.stellar_energy_docking[force.index] or {}
    validate_existing_docks(force)
    try_dock(force)

    for ship_index, dock in pairs(storage.stellar_energy_docking[force.index]) do
      local ship = force.platforms[ship_index]
      local station = force.platforms[dock.station_index]
      if ship and ship.valid and station and station.valid then
        send_one_cargo_pod(ship, station)
      end
    end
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
  script.on_event(defines.events.on_cargo_pod_delivered_cargo,
    on_cargo_pod_delivered)
end

return M
