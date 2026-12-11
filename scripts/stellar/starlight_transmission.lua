local balance = require("config.balance")
local M = {}

local TRANSMITTER = "stellar-concentrated-starlight-transmitter"
local RECEIVER = "stellar-concentrated-starlight-receiver"
local FLUID = "stellar-concentrated-starlight"
local STORAGE_KEY = "stellar_energy_starlight_transmission"
local STATION_LOCATION = "stellar-orbit"
local REFERENCE_LOCATION = "vulcanus"

local function state()
  storage[STORAGE_KEY] = storage[STORAGE_KEY] or {links = {}, tooltip_ids = {}}
  local s = storage[STORAGE_KEY]
  s.links = s.links or {}
  s.tooltip_ids = s.tooltip_ids or {}
  return s
end

local function find_platform_by_index(force, platform_index)
  if not (force and force.valid and platform_index) then return nil end
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.index == platform_index then return platform end
  end
  return nil
end

local function find_entity_with_platform(unit_number, force, entity_name)
  if not (unit_number and force and force.valid) then return nil, nil end
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.surface and platform.surface.valid then
      local found = platform.surface.find_entities_filtered{
        name = entity_name and {entity_name} or {TRANSMITTER, RECEIVER}
      }
      for _, entity in pairs(found) do
        if entity.valid and entity.unit_number == unit_number then
          return entity, platform
        end
      end
    end
  end
  return nil, nil
end

local function get_platform_for_entity(entity, force)
  if not (entity and entity.valid) then return nil end
  local _, platform = find_entity_with_platform(entity.unit_number, force, entity.name)
  return platform
end

local function is_station_platform(platform, force)
  if not (platform and platform.valid and force and force.valid) then return false end
  local registered = storage.stellar_energy_station_created
      and storage.stellar_energy_station_created[force.index]
  return registered ~= nil and platform.index == registered
      and platform.space_location and platform.space_location.name == STATION_LOCATION
end

local function find_entity_by_unit_number(unit_number, force)
  local entity = find_entity_with_platform(unit_number, force)
  return entity
end

local function find_entity_by_unit_number_any(unit_number)
  for _, force in pairs(game.forces) do
    local entity = find_entity_by_unit_number(unit_number, force)
    if entity then return entity end
  end
  return nil
end

local function build_route_graph()
  local graph = {}
  for _, connection in pairs(prototypes.space_connection) do
    local from = connection.from and connection.from.name
    local to = connection.to and connection.to.name
    local length = connection.length
    if from and to and type(length) == "number" and length >= 0 then
      graph[from] = graph[from] or {}
      graph[to] = graph[to] or {}
      graph[from][#graph[from] + 1] = {name = to, length = length}
      graph[to][#graph[to] + 1] = {name = from, length = length}
    end
  end
  return graph
end

local function route_distances_from_reference()
  local graph = build_route_graph()
  local distances, visited = {[REFERENCE_LOCATION] = 0}, {}
  while true do
    local current, current_distance
    for name, distance in pairs(distances) do
      if not visited[name] and (not current_distance or distance < current_distance) then
        current, current_distance = name, distance
      end
    end
    if not current then break end
    visited[current] = true
    for _, edge in pairs(graph[current] or {}) do
      local candidate = current_distance + edge.length
      if distances[edge.name] == nil or candidate < distances[edge.name] then
        distances[edge.name] = candidate
      end
    end
  end
  return distances
end

local function station_route_distance(force, distances)
  local index = storage.stellar_energy_station_created
      and storage.stellar_energy_station_created[force.index]
  local platform = find_platform_by_index(force, index)
  if not (platform and platform.space_location
      and platform.space_location.name == STATION_LOCATION) then return nil end
  return distances[STATION_LOCATION]
end

local function update_receiver_tooltip(receiver, transmitter_id)
  if not (receiver and receiver.valid) then return end
  local s = state()
  local id = s.tooltip_ids[receiver.unit_number]
  local value = transmitter_id and tostring(transmitter_id)
      or {"stellar-energy.receiver-not-connected"}
  local field = {
    name = {"stellar-energy.receiver-linked-transmitter"},
    value = value,
    order = 20
  }
  if id then field.id = id end
  local ok, new_id = pcall(function() return receiver.set_tooltip_field(field) end)
  if ok and new_id then s.tooltip_ids[receiver.unit_number] = new_id end
end

local function receiver_platforms(force)
  local result = {}
  local station_index = storage.stellar_energy_station_created
      and storage.stellar_energy_station_created[force.index]
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.index ~= station_index
        and platform.space_location and platform.space_location.type == "planet"
        and platform.surface and platform.surface.valid then
      result[#result + 1] = platform
    end
  end
  return result
end

function M.get_linked_transmitter_id(receiver_id)
  for transmitter_id, linked_receiver_id in pairs(state().links) do
    if linked_receiver_id == receiver_id then return transmitter_id end
  end
  return nil
end

function M.get_linked_receiver_id(transmitter_id)
  return state().links[transmitter_id]
end

function M.get_receivers(force)
  local result = {}
  if not (force and force.valid) then return result end
  local s = state()
  local claimed = {}
  for _, receiver_id in pairs(s.links) do claimed[receiver_id] = true end
  for _, platform in pairs(receiver_platforms(force)) do
    for _, entity in pairs(platform.surface.find_entities_filtered{name = RECEIVER}) do
      if entity.valid and not claimed[entity.unit_number] then
        result[#result + 1] = {
          unit_number = entity.unit_number,
          platform_name = platform.name,
          location_name = platform.space_location.name
        }
      end
    end
  end
  table.sort(result, function(a, b) return a.unit_number < b.unit_number end)
  return result
end

function M.assign(transmitter, receiver_id)
  if not (transmitter and transmitter.valid and transmitter.name == TRANSMITTER) then
    return false, {"stellar-energy.transmitter-invalid"}
  end
  local force = transmitter.force
  local transmitter_found, transmitter_platform =
      find_entity_with_platform(transmitter.unit_number, force, TRANSMITTER)
  if not (transmitter_found and is_station_platform(transmitter_platform, force)) then
    return false, {"stellar-energy.transmitter-must-be-on-station"}
  end
  local receiver, receiver_platform =
      find_entity_with_platform(receiver_id, force, RECEIVER)
  if not (receiver and receiver_platform and receiver_platform.space_location
      and receiver_platform.space_location.type == "planet") then
    return false, {"stellar-energy.receiver-not-found"}
  end

  local s = state()
  for tx_id, rx_id in pairs(s.links) do
    if rx_id == receiver_id and tx_id ~= transmitter.unit_number then
      return false, {"stellar-energy.receiver-already-linked"}
    end
  end
  local previous_id = s.links[transmitter.unit_number]
  if previous_id then
    local previous = find_entity_by_unit_number(previous_id, force)
    if previous then update_receiver_tooltip(previous, nil) end
  end
  s.links[transmitter.unit_number] = receiver_id
  update_receiver_tooltip(receiver, transmitter.unit_number)
  return true
end

local function unlink(transmitter_id, force)
  local s = state()
  local receiver_id = s.links[transmitter_id]
  if receiver_id then
    local receiver = force
        and find_entity_by_unit_number(receiver_id, force)
        or find_entity_by_unit_number_any(receiver_id)
    if receiver then update_receiver_tooltip(receiver, nil) end
  end
  s.links[transmitter_id] = nil
end

local function transfer_pair(transmitter, receiver, dt, distances)
  -- Fluidbox amounts are internally quantized by the game. Avoid sending
  -- positive Lua fractions that round down to zero in the FluidBox API.
  local MIN_FLUID_AMOUNT = 0.001

  local source_fluid = transmitter.get_fluid(1)
  if not source_fluid or source_fluid.name ~= FLUID then return end
  local target_fluid = receiver.get_fluid(1)
  if target_fluid and target_fluid.name ~= FLUID then return end

  local target_capacity = receiver.get_fluid_capacity(1) or 0
  local target_amount = target_fluid and target_fluid.amount or 0
  local free_capacity = math.max(0, target_capacity - target_amount)
  if free_capacity <= 0 then return end

  local target_platform = get_platform_for_entity(receiver, receiver.force)
  local station_distance = station_route_distance(transmitter.force, distances)
  local target_location = target_platform and target_platform.space_location
  local target_distance = target_location and distances[target_location.name]
  if not (station_distance and target_distance) then return end

  -- Measure both endpoints from Vulcanus, then use the difference between
  -- their shortest route distances as the actual interworld route length.
  local distance_km = math.abs(target_distance - station_distance)
  local rule = balance.starlight_transmission
  local loss_percent = math.min(rule.max_loss_percent,
      (distance_km / 100) * rule.loss_per_100_km)
  local efficiency = math.max(0.01, 1 - loss_percent / 100)

  local rate_limit = rule.units_per_second * dt
  local source_amount = math.min(source_fluid.amount, rate_limit, free_capacity / efficiency)
  if source_amount < MIN_FLUID_AMOUNT then return end

  -- Factorio 2.1 remove_fluid takes a storage index and amount, and
  -- returns the actual Fluid record that was removed.
  local removed_fluid = transmitter.remove_fluid(1, source_amount)
  if not removed_fluid then return end
  local removed = removed_fluid.amount
  if not removed or removed < MIN_FLUID_AMOUNT then return end
  local delivered = removed * efficiency

  -- Extremely small fractional transfers can underflow to zero. Fluidbox
  -- add_fluid rejects zero (and negative) amounts, so restore the source
  -- amount and skip this transfer instead of raising a runtime error.
  if not (type(delivered) == "number" and delivered >= MIN_FLUID_AMOUNT) then
    if removed >= MIN_FLUID_AMOUNT then
      transmitter.add_fluid(1, {
        name = FLUID,
        amount = removed,
        temperature = removed_fluid.temperature
      })
    end
    return
  end

  local accepted = receiver.add_fluid(1, {
    name = FLUID,
    amount = delivered,
    temperature = removed_fluid.temperature
  }) or 0

  if accepted + 0.000001 < delivered then
    local restore = removed * math.max(0, (delivered - accepted) / delivered)
    if restore >= MIN_FLUID_AMOUNT then
      transmitter.add_fluid(1, {
        name = FLUID,
        amount = restore,
        temperature = removed_fluid.temperature
      })
    end
  end
end

local function refresh_and_transfer()
  local s = state()
  local distances = route_distances_from_reference()
  local station_transmitters = {}

  -- Build one global index first. This avoids accidentally deleting another
  -- force's links while iterating through game.forces.
  for _, force in pairs(game.forces) do
    local station_index = storage.stellar_energy_station_created
        and storage.stellar_energy_station_created[force.index]
    local station = find_platform_by_index(force, station_index)
    if station and station.surface and station.surface.valid then
      for _, transmitter in pairs(station.surface.find_entities_filtered{name = TRANSMITTER}) do
        if transmitter.valid then
          station_transmitters[transmitter.unit_number] = transmitter
        end
      end
    end
  end

  -- Each saved link is processed exactly once, against its actual force.
  for transmitter_id, receiver_id in pairs(s.links) do
    local transmitter = station_transmitters[transmitter_id]
    if not (transmitter and transmitter.valid) then
      unlink(transmitter_id, nil)
    else
      local receiver = find_entity_by_unit_number(receiver_id, transmitter.force)
      if not (receiver and receiver.valid and receiver.name == RECEIVER) then
        unlink(transmitter_id, transmitter.force)
      else
        transfer_pair(transmitter, receiver, 59 / 60, distances)
      end
    end
  end

  -- Refresh the dynamic hover field for every receiver, including unassigned ones.
  for _, force in pairs(game.forces) do
    for _, platform in pairs(receiver_platforms(force)) do
      for _, receiver in pairs(platform.surface.find_entities_filtered{name = RECEIVER}) do
        if receiver.valid then
          local linked_by = nil
          for tx_id, rx_id in pairs(s.links) do
            if rx_id == receiver.unit_number then linked_by = tx_id break end
          end
          update_receiver_tooltip(receiver, linked_by)
        end
      end
    end
  end
end

function M.register()
  state()
  -- Use a dedicated interval so this module does not replace the existing
  -- 60-tick collector/docking handlers or the 61-tick station scan.
  script.on_nth_tick(59, function()
    refresh_and_transfer()
  end)
end

return M
