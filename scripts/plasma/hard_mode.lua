-- ============================================================
-- STELLAR ENERGY - HARD MODE RUNTIME MECHANIC
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- In hard mode the fusion reactor keeps its native 1:1 fluid conversion,
-- but config.balance sets its max_fluid_usage to the small *hot* plasma
-- output rate. The native engine therefore produces exactly the configured
-- hot plasma per cycle while natively consuming only a tiny amount of cold
-- plasma. This script draws the remaining cold plasma from the reactor's
-- input storage so the full configured cold charge is consumed per cycle.
--
-- The native fusion-reactor burner ties fuel consumption to max_fluid_usage,
-- so lowering max_fluid_usage would stretch the burn time of a fuel cell.
-- To keep the burn time fixed at the configured cycle length regardless of
-- the conversion rate, this script takes over the burner timing: it drives
-- LuaBurner::remaining_burning_fuel down over exactly one cycle and voids the
-- cell (LuaBurner::currently_burning = nil) when it is spent. The native
-- per-tick decrement is overwritten every tick, so fuel is consumed exactly
-- once by this script and never in parallel by the engine.
--
-- The script is a no-op in easy mode, so the original balance and mechanics
-- are completely untouched.
--
-- Only the reactor needs scripting: the heater is a boiler whose
-- fluid_usage_per_tick is set from config.balance, so it already consumes
-- hot plasma gradually and pauses natively when hot plasma is missing.
--
-- Uses the Factorio 2.1.7+ fluid API (LuaEntity::get_fluid_filter /
-- get_fluid / remove_fluid with a FluidStorageIndex) and the read/write
-- LuaBurner::remaining_burning_fuel / currently_burning properties. The
-- legacy entity.fluidbox / LuaFluidBox interface is intentionally not used.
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

-- Find the input fluid storage index whose filter is the tier's cold plasma.
local function find_cold_input_index(entity, cold_name)
  local count = entity.fluids_count or 0
  for index = 1, count do
    local ok, filter = pcall(function()
      return entity.get_fluid_filter(index)
    end)
    if ok and filter and filter.name == cold_name then
      return index
    end
  end
  return nil
end

local function process_reactor(entity, state)
  local suffix = entity.name:match("(mk[1-4])$")
  if not suffix then return end

  local key = entity.unit_number
  local record = state[key]
  if not record then
    record = { carry = 0, input_index = nil }
    state[key] = record
  end

  -- Only draw extra cold while the reactor is actually converting: fuel
  -- burning, powered, cold present and output not full. The native engine
  -- reports this single condition through the working status, so we gate on
  -- it to avoid removing cold that cannot be turned into hot plasma.
  if entity.status ~= defines.entity_status.working then
    record.carry = 0
    return
  end

  -- Scripted fuel timing: force the currently-burning cell to last exactly
  -- one configured cycle, independent of the native max_fluid_usage coupling.
  -- The native per-tick decrement is overwritten here, so the cell is spent
  -- once by this script and never in parallel by the engine.
  local burner_ok, burner = pcall(function()
    return entity.burner
  end)
  if burner_ok and burner then
    local burning_ok, currently_burning = pcall(function()
      return burner.currently_burning
    end)
    if burning_ok and currently_burning and currently_burning.name then
      local item_proto = currently_burning.name
      local fuel_value = item_proto.fuel_value or 0
      local quality_name = currently_burning.quality
        and currently_burning.quality.name or ""
      local signature = item_proto.name .. "|" .. quality_name

      if fuel_value > 0 then
        if record.burn_signature ~= signature then
          record.burn_signature = signature
          record.fuel_burned = 0
        end

        local cycle_ticks = balance.modes.hard.reactor_cycle_seconds * 60
        record.fuel_burned = record.fuel_burned + fuel_value / cycle_ticks

        if record.fuel_burned >= fuel_value then
          -- Cell fully spent: void it so the engine advances to the next one.
          pcall(function()
            burner.currently_burning = nil
          end)
          record.burn_signature = nil
          record.fuel_burned = 0
        else
          -- Overwrite the native remaining fuel with the scripted schedule.
          pcall(function()
            burner.remaining_burning_fuel = fuel_value - record.fuel_burned
          end)
        end
      end
    end
  end

  local cold_name = "stellar-plasma-cold-" .. suffix
  local index = record.input_index
  if not index then
    index = find_cold_input_index(entity, cold_name)
    record.input_index = index
  end
  if not index then return end

  local available = 0
  local ok, fluid = pcall(function()
    return entity.get_fluid(index)
  end)
  if ok and fluid then
    available = fluid.amount or 0
  end
  if available <= 0 then
    record.carry = 0
    return
  end

  -- Accumulate the fractional per-tick draw so the total per cycle stays
  -- exact despite integer fluid removal.
  record.carry = record.carry + balance.reactor_cold_plasma_per_tick()
  local to_remove = math.floor(record.carry)
  if to_remove <= 0 then return end

  if to_remove > available then
    to_remove = available
  end

  local removed = 0
  pcall(function()
    local result = entity.remove_fluid(index, to_remove)
    if result then
      removed = result.amount or to_remove
    else
      removed = to_remove
    end
  end)

  record.carry = record.carry - removed
  if record.carry < 0 then
    record.carry = 0
  end
end

function hard_mode.on_tick()
  -- Cheap early-out: easy mode never runs any reactor logic.
  if balance.mode ~= "hard" then return end

  local state = storage.stellar_energy_hard_mode
  if not state then
    state = {}
    storage.stellar_energy_hard_mode = state
  end

  for _, surface in pairs(game.surfaces) do
    local entities = surface.find_entities_filtered({ type = "fusion-reactor" })
    for _, entity in pairs(entities) do
      if is_hard_reactor(entity) then
        process_reactor(entity, state)
      end
    end
  end
end

-- Drop per-reactor bookkeeping when a reactor is removed so state does not
-- accumulate stale entries across a long session.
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
    defines.events.on_entity_removed,
    defines.events.on_robot_prebuilt_mined
  }, hard_mode.on_reactor_removed)
end

return hard_mode