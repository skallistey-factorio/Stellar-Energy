-- Planet-local concentrated starlight transmission.
-- One transmitter on a planet's orbital platform automatically feeds
-- the single receiver on that planet's surface. No cross-planet links exist.
local balance = require("config.balance")
local M = {}

local TRANSMITTER = "stellar-orbit-starlight-transmitter"
local RECEIVER = "stellar-planet-starlight-receiver"
local FLUID = "stellar-concentrated-starlight"
local MIN_FLUID_AMOUNT = 0.000001
local ITEM_TX = TRANSMITTER
local ITEM_RX = RECEIVER
local function rule()
  return balance.planetary_starlight_transmission
end

local function platform_for_surface(force, surface)
  if not (force and force.valid and surface and surface.valid) then return nil end
  for _, platform in pairs(force.platforms) do
    if platform.valid and platform.surface and platform.surface.valid
        and platform.surface.index == surface.index then
      return platform
    end
  end
  return nil
end

local function planet_surface(location)
  if not (location and location.valid and location.type == "planet") then return nil end
  local surface = game.surfaces[location.name]
  if surface and surface.valid then return surface end
  return nil
end

local function find_receiver(force, location)
  local surface = planet_surface(location)
  if not surface then return nil end
  local found = surface.find_entities_filtered{name = RECEIVER, force = force}
  for _, entity in pairs(found) do
    if entity.valid then return entity end
  end
  return nil
end

local function reject_placement(entity, item_name, player_index, reason)
  if not (entity and entity.valid) then return end
  local surface, position, force = entity.surface, entity.position, entity.force
  entity.destroy()
  if surface and surface.valid then
    surface.spill_item_stack{
      position = position,
      stack = {name = item_name, count = 1},
      enable_looted = true,
      force = force
    }
  end
  if player_index then
    local player = game.get_player(player_index)
    if player and player.valid then player.print({"", "[Stellar Energy] ", reason}) end
  end
end

local function validate_built_entity(event, entity_name, item_name)
  local entity = event.created_entity or event.entity
  if not (entity and entity.valid and entity.name == entity_name) then return end
  local force = entity.force
  local platform = platform_for_surface(force, entity.surface)

  if entity_name == TRANSMITTER then
    if not (platform and platform.space_location
        and platform.space_location.type == "planet") then
      reject_placement(entity, item_name, event.player_index,
        "Орбитальный передатчик можно строить только на платформе вокруг планеты.")
      return
    end
    -- Enforce one active orbital transmitter per planet, even if the force
    -- has more than one platform orbiting the same world.
    for _, candidate in pairs(force.platforms) do
      if candidate.valid and candidate.space_location
          and candidate.space_location.type == "planet"
          and candidate.space_location.name == platform.space_location.name
          and candidate.surface and candidate.surface.valid then
        local existing = candidate.surface.find_entities_filtered{name = TRANSMITTER, force = force}
        for _, other in pairs(existing) do
          if other.valid and other.unit_number ~= entity.unit_number then
            reject_placement(entity, item_name, event.player_index,
              "Для этой планеты уже установлен орбитальный передатчик.")
            return
          end
        end
      end
    end
    local surface = planet_surface(platform.space_location)
    if surface then
      local receivers = surface.find_entities_filtered{name = RECEIVER, force = force}
      if #receivers > 1 then
        reject_placement(entity, item_name, event.player_index,
          "На поверхности этой планеты уже установлено больше одного приёмника.")
        return
      end
    end
  else
    if platform then
      reject_placement(entity, item_name, event.player_index,
        "Планетарный приёмник можно строить только на поверхности планеты.")
      return
    end
    local location = prototypes.space_location[entity.surface.name]
    if not (location and location.type == "planet") then
      reject_placement(entity, item_name, event.player_index,
        "Планетарный приёмник можно строить только на поверхности планеты.")
      return
    end
    local existing = entity.surface.find_entities_filtered{name = RECEIVER, force = force}
    for _, other in pairs(existing) do
      if other.valid and other.unit_number ~= entity.unit_number then
        reject_placement(entity, item_name, event.player_index,
          "На поверхности этой планеты уже установлен планетарный приёмник.")
        return
      end
    end
  end
end

local function transfer(transmitter, receiver, dt)
  local input = transmitter.get_fluid(1)
  if not (input and input.name == FLUID and input.amount > MIN_FLUID_AMOUNT) then return end
  local output = receiver.get_fluid(1)
  if output and output.name ~= FLUID then return end
  local capacity = receiver.get_fluid_capacity(1) or 0
  local amount = output and output.amount or 0
  local free = math.max(0, capacity - amount)
  local settings = rule()
  local efficiency = settings.efficiency
  if free <= 0 or efficiency <= 0 then return end

  -- The configured rate applies to fluid removed from the orbital transmitter.
  local source_amount = math.min(input.amount,
      settings.units_per_second * dt, free / efficiency)
  if source_amount <= MIN_FLUID_AMOUNT
      or source_amount * efficiency <= MIN_FLUID_AMOUNT then return end

  local removed_fluid = transmitter.remove_fluid(1, source_amount)
  if not (removed_fluid and removed_fluid.amount
      and removed_fluid.amount > MIN_FLUID_AMOUNT) then return end

  local delivered = removed_fluid.amount * efficiency
  -- Never pass zero/tiny floating-point remnants to LuaFluidBox.add_fluid.
  if delivered <= MIN_FLUID_AMOUNT then
    if removed_fluid.amount > MIN_FLUID_AMOUNT then
      transmitter.add_fluid(1, {
        name = FLUID,
        amount = removed_fluid.amount,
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

  if accepted + MIN_FLUID_AMOUNT < delivered then
    local restore = removed_fluid.amount * ((delivered - accepted) / delivered)
    if restore > MIN_FLUID_AMOUNT then
      transmitter.add_fluid(1, {
        name = FLUID,
        amount = restore,
        temperature = removed_fluid.temperature
      })
    end
  end
end

local function tick()
  for _, force in pairs(game.forces) do
    local processed_planets = {}
    for _, platform in pairs(force.platforms) do
      if platform.valid and platform.space_location
          and platform.space_location.type == "planet"
          and platform.surface and platform.surface.valid then
        local transmitters = platform.surface.find_entities_filtered{
          name = TRANSMITTER, force = force
        }
        local planet_name = platform.space_location.name
        if #transmitters > 0 and not processed_planets[planet_name] then
          processed_planets[planet_name] = true
          local receiver = find_receiver(force, platform.space_location)
          if receiver then transfer(transmitters[1], receiver, 58 / 60) end
        end
      end
    end
  end
end

local function validate_any_built_entity(event)
  validate_built_entity(event, TRANSMITTER, ITEM_TX)
  validate_built_entity(event, RECEIVER, ITEM_RX)
end

local function chain_event(event_id, callback)
  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end

function M.register()
  -- Chain with the collector, docking, reactor and balance handlers instead
  -- of replacing their registrations.
  chain_event(defines.events.on_space_platform_built_entity, validate_any_built_entity)
  chain_event(defines.events.on_built_entity, validate_any_built_entity)
  chain_event(defines.events.on_robot_built_entity, validate_any_built_entity)
  chain_event(defines.events.script_raised_built, validate_any_built_entity)
  chain_event(defines.events.script_raised_revive, validate_any_built_entity)
  script.on_nth_tick(58, tick)
end

return M
