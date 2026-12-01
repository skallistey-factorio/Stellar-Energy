-- ============================================================
-- STELLAR ENERGY - HARD MODE PLASMA COST
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- The fusion reactor performs its native 1:1 conversion:
--   10 cold plasma -> 10 hot plasma per fuel cell.
--
-- Hard-mode prototype data sets:
--   * max_fluid_usage so the native conversion takes 15 seconds.
--   * a 250 MJ fuel cell, which the native fusion-reactor burns in
--     15 seconds at that output rate.
--
-- This script adds the remaining 1990 cold plasma cost. It does NOT
-- control or overwrite fuel burning. Instead it reads the actual amount
-- of fuel energy consumed by the native burner and charges cold plasma
-- proportionally. Native pauses therefore pause the extra cold-plasma cost.
--
-- Reactors are cached when built and rebuilt only on configuration changes.
-- No world-wide entity search is performed every tick.
--
-- Easy Mode is untouched and this module is a no-op in that mode.
-- ============================================================

local balance = require("config.balance")

local hard_mode = {}

local REACTOR_PATTERN = "^stellar%-plasma%-reactor%-mk[1-4]$"

local function is_hard_reactor(entity)
  return entity
    and entity.valid
    and entity.type == "fusion-reactor"
    and entity.name:match(REACTOR_PATTERN) ~= nil
end

local function find_cold_input_index(entity, cold_name)
  for index = 1, (entity.fluids_count or 0) do
    local filter = entity.get_fluid_filter(index)
    if filter and filter.name == cold_name then
      return index
    end
  end
  return nil
end

local function fuel_signature(currently_burning)
  if not currently_burning or not currently_burning.name then
    return nil
  end

  local item = currently_burning.name
  local quality = currently_burning.quality
  return item.name .. "|" .. (quality and quality.name or "normal"), item
end

local function new_record(entity, seed_burner_state)
  local suffix = entity.name:match("(mk[1-4])$")
  local record = {
    entity = entity,
    cold_input_index = find_cold_input_index(
      entity,
      "stellar-plasma-cold-" .. suffix
    ),
    cold_debt = 0,
    fuel_signature = nil,
    last_remaining_fuel = nil
  }

  if seed_burner_state then
    local burner = entity.burner
    local burning = burner and burner.currently_burning
    local signature = fuel_signature(burning)
    if signature then
      record.fuel_signature = signature
      record.last_remaining_fuel = burner.remaining_burning_fuel
    end
  end

  return record
end

-- Returns the fuel energy consumed since the previous script tick.
-- Fuel is allowed to burn natively; no burner properties are written.
local function read_native_fuel_burn(entity, record)
  local burner = entity.burner
  if not burner then
    record.fuel_signature = nil
    record.last_remaining_fuel = nil
    return 0
  end

  local burning = burner.currently_burning
  local signature, item = fuel_signature(burning)

  if not signature then
    -- The native burner has just finished its previous cell.
    local burned = record.last_remaining_fuel or 0
    record.fuel_signature = nil
    record.last_remaining_fuel = nil
    return math.max(0, burned)
  end

  local remaining = burner.remaining_burning_fuel
  local fuel_value = item.fuel_value or 0
  if fuel_value <= 0 then
    record.fuel_signature = signature
    record.last_remaining_fuel = remaining
    return 0
  end

  local previous = record.last_remaining_fuel
  local burned = 0

  if record.fuel_signature == signature and previous ~= nil then
    if remaining <= previous then
      burned = previous - remaining
    else
      -- A same-type cell ended and the next one started between observations.
      burned = previous + math.max(0, fuel_value - remaining)
    end
  elseif record.fuel_signature ~= nil and previous ~= nil then
    -- The burner switched to a different item/quality.
    burned = previous + math.max(0, fuel_value - remaining)
  else
    -- First observation for a newly built reactor. Count only the portion
    -- already consumed from this cell, not a synthetic 15-second timer.
    burned = math.max(0, fuel_value - remaining)
  end

  record.fuel_signature = signature
  record.last_remaining_fuel = remaining
  return burned
end

local function remove_cold_debt(entity, record)
  if record.cold_debt <= 0 then
    return
  end

  local index = record.cold_input_index
  if not index then
    return
  end

  local fluid = entity.get_fluid(index)
  local available = fluid and fluid.amount or 0
  if available <= 0 then
    return
  end

  local requested = math.min(record.cold_debt, available)
  local removed_fluid = entity.remove_fluid(index, requested)
  local removed = removed_fluid and removed_fluid.amount or 0

  -- Never assume a removal succeeded: remove_fluid returns nil when it
  -- cannot remove fluid. Any unpaid amount remains as debt in storage.
  record.cold_debt = math.max(0, record.cold_debt - removed)
end

local function process_reactor(entity, record)
  local burned_energy = read_native_fuel_burn(entity, record)
  if burned_energy > 0 then
    record.cold_debt = record.cold_debt
      + burned_energy * balance.reactor_extra_cold_per_fuel_joule()
  end

  remove_cold_debt(entity, record)
end

function hard_mode.on_tick()
  if balance.mode ~= "hard" then
    return
  end

  local state = storage.stellar_energy_hard_mode
  if not state then
    state = {}
    storage.stellar_energy_hard_mode = state
  end

  for unit_number, record in pairs(state) do
    local entity = record.entity
    if is_hard_reactor(entity) then
      process_reactor(entity, record)
    else
      state[unit_number] = nil
    end
  end
end

function hard_mode.on_reactor_built(event)
  if balance.mode ~= "hard" then
    return
  end

  local entity = event.entity or event.destination
  if not is_hard_reactor(entity) or not entity.unit_number then
    return
  end

  storage.stellar_energy_hard_mode = storage.stellar_energy_hard_mode or {}
  storage.stellar_energy_hard_mode[entity.unit_number] =
    new_record(entity, false)
end

function hard_mode.rebuild()
  storage.stellar_energy_hard_mode = {}

  if balance.mode ~= "hard" then
    return
  end

  local state = storage.stellar_energy_hard_mode
  for _, surface in pairs(game.surfaces) do
    local entities = surface.find_entities_filtered({type = "fusion-reactor"})
    for _, entity in pairs(entities) do
      if is_hard_reactor(entity) then
        state[entity.unit_number] = new_record(entity, true)
      end
    end
  end
end

function hard_mode.on_reactor_removed(event)
  local entity = event.entity or event.destination
  local unit_number = entity and entity.unit_number
  if unit_number and storage.stellar_energy_hard_mode then
    storage.stellar_energy_hard_mode[unit_number] = nil
  end
end

function hard_mode.register()
  script.on_tick(hard_mode.on_tick)

  script.on_event({
    defines.events.on_built_entity,
    defines.events.on_robot_built_entity,
    defines.events.script_raised_built,
    defines.events.on_entity_cloned,
    defines.events.on_space_platform_built_entity
  }, hard_mode.on_reactor_built)

  script.on_event({
    defines.events.on_player_mined_entity,
    defines.events.on_robot_mined_entity,
    defines.events.on_space_platform_mined_entity,
    defines.events.on_entity_died,
    defines.events.script_raised_destroy
  }, hard_mode.on_reactor_removed)
end

return hard_mode
