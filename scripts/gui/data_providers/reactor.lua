local ReactorData = {}

local balance = require("config.balance")
local Utils = require("scripts.gui.core.utils")
local hard_mode = require("scripts.plasma.hard_mode")

function ReactorData.get_core_entity(shell)
  if balance.mode == "hard" then
    return hard_mode.get_core_entity(shell)
  end
  return shell
end

-- Check if reactor is operating (cold plasma + fuel burning + working status)
function ReactorData.get_reactor_state(entity)
  if not (entity and entity.valid) then
    return false, "unknown"
  end

  local suffix = entity.name:match("(mk[1-4])$")
  if not suffix then
    return false, "unknown-reactor-level"
  end

  if balance.mode == "hard" then
    if entity.status == defines.entity_status.working then
      return true, "working"
    end

    if entity.status == defines.entity_status.fluid_ingredient_shortage then
      return false, "no-cold-plasma"
    end

    if entity.status == defines.entity_status.item_ingredient_shortage then
      return false, "fuel-not-burning"
    end

    return false, "status-" .. tostring(entity.status)
  end

  -- Check cold plasma.
  local cold_amount = 0
  local ok, contents = pcall(function()
    return entity.get_fluid_contents()
  end)
  if ok and contents then
    cold_amount = contents["stellar-plasma-cold-" .. suffix] or 0
  end

  if cold_amount <= 0 then
    return false, "no-cold-plasma"
  end

  -- Check actual fuel combustion.
  local burner_ok, is_burning = pcall(function()
    return entity.burner ~= nil
      and entity.burner.currently_burning ~= nil
  end)

  if not burner_ok or not is_burning then
    return false, "fuel-not-burning"
  end

  -- Check that the reactor is actually working.
  if entity.status ~= defines.entity_status.working then
    return false, "status-" .. tostring(entity.status)
  end

  return true, "working"
end

-- Get reactor power input from the central config.
function ReactorData.get_power_input(entity_name)
  local suffix = tostring(entity_name):match("(mk[1-4])$")
  if not suffix then return "-" end
  local level = balance.reactors[suffix]
  if not level then return "-" end
  return Utils.format_power_text(level.power_input)
end

-- Get max fluid usage per tick from prototype.
-- LuaEntityPrototype does not expose max_fluid_usage in Factorio 2.1 Runtime API
-- (it is a prototype-definition field only). Try the runtime method first;
-- fall back to the mod's central configuration (config.balance).
-- The method is called without arguments: passing a LuaEntityPrototype as the first
-- argument is interpreted as a quality identifier and raises
-- "Invalid QualityID: expected LuaQualityPrototype or string." in Factorio 2.1.
function ReactorData.get_max_fluid_usage(prototype)
  if not prototype then return nil end

  local suffix = prototype.name and prototype.name:match("(mk[1-4])$")
  if not suffix then return nil end

  if balance.mode == "hard" then
    return balance.reactor_cold_plasma_per_tick(suffix)
  end

  -- Easy Mode: use the native fusion-reactor throughput.
  if type(prototype.get_fluid_usage_per_tick) == "function" then
    local value = prototype.get_fluid_usage_per_tick()
    if type(value) == "number" and value > 0 then
      return value
    end
  end

  return balance.reactor_cold_plasma_per_tick(suffix)
end

-- Get target temperature from prototype
function ReactorData.get_target_temperature(prototype)
  return prototype.target_temperature or 0
end

-- Get current temperature from entity
function ReactorData.get_temperature(entity)
  return entity.temperature or 0
end

-- Get fuel burning state and progress from entity burner
function ReactorData.get_fuel_burning_state(entity)
  if balance.mode == "hard" and entity and entity.valid then
    local progress = math.max(0, math.min(1, entity.crafting_progress or 0))
    local is_working = entity.status == defines.entity_status.working
    local suffix = entity.name:match("(mk[1-4])$")

    return {
      state = (progress > 0 or is_working) and "burning" or "waiting",
      burning_name = suffix and ("stellar-plasma-fuel-" .. suffix) or nil,
      remaining_energy = 1 - progress,
      max_energy = 1,
      progress = progress
    }
  end

  if not (entity and entity.valid) then
    return {
      state = "unknown",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  local burner_ok, burner = pcall(function()
    return entity.burner
  end)

  if not burner_ok or not burner then
    return {
      state = "no_burner",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  local currently_burning = nil
  local burning_ok, burning = pcall(function()
    return burner.currently_burning
  end)
  if burning_ok and burning then
    currently_burning = burning
  end

  if not currently_burning then
    return {
      state = "waiting",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  local remaining_energy = 0
  local remaining_ok, remaining = pcall(function()
    return burner.remaining_burning_fuel
  end)
  if remaining_ok and type(remaining) == "number" then
    remaining_energy = remaining
  end

  -- currently_burning is ItemIDAndQualityIDPair:
  -- currently_burning.name is LuaItemPrototype (not string)
  -- currently_burning.quality is LuaQualityPrototype
  -- Get string name and fuel_value from the prototype directly
  local item_proto = currently_burning.name
  local item_name = nil
  local max_energy = 0
  if item_proto and item_proto.valid then
    item_name = item_proto.name
    max_energy = item_proto.fuel_value or 0
  end

  local progress = 0
  if max_energy > 0 then
    progress = math.max(0, math.min(1, 1 - (remaining_energy / max_energy)))
  end

  return {
    state = "burning",
    burning_name = item_name,
    remaining_energy = remaining_energy,
    max_energy = max_energy,
    progress = progress
  }
end

return ReactorData