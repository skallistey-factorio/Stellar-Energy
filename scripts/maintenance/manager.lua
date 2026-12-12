local common = require("config.maintenance.common")
local inventory = require("scripts.maintenance.inventory")

local M = {}
local configs = {}

local BURNER_NAME = "stellar-maintenance-burner"
local REPAIR_ENGINE_VERSION = 2

local function add_config(config)
  configs[config.entity] = config
end

add_config(require("config.maintenance.starlight-collector"))
add_config(require("config.maintenance.starlight-processor"))
for _, config in ipairs(require("config.maintenance.starlight-transmission")) do
  add_config(config)
end
add_config(require("config.maintenance.stellar-plasma-converter"))
add_config(require("config.maintenance.stellar-plasma-generator"))
for _, config in ipairs(require("config.maintenance.docking")) do
  add_config(config)
end

local function enabled()
  local setting = settings.global["stellar-energy-maintenance-enabled"]
  return not setting or setting.value
end

local function valid(object)
  return object and object.valid
end

local function state()
  storage.stellar_energy_maintenance =
    storage.stellar_energy_maintenance or {records = {}}

  local maintenance = storage.stellar_energy_maintenance
  maintenance.records = maintenance.records or {}
  maintenance.active_repairs = maintenance.active_repairs or {}
  return maintenance
end

local function key(entity)
  return entity.unit_number
end

local function kit_name(entity_name, construction_id)
  return "stellar-repair-kit-" .. entity_name .. "-" .. construction_id
end

local function create_record(entity)
  local config = configs[entity.name]
  if not config or not entity.unit_number then return end

  local constructions = {}
  for _, part in ipairs(config.constructions) do
    constructions[#constructions + 1] = {
      id = part[1],
      name = part[2],
      material = part[3],
      kit = kit_name(entity.name, part[1]),
      wear = 0,
      stock = 0,
      repair_in_progress = false,
      repair_burner = nil,
      repair_burn_started = false
    }
  end

  local store, proxy = inventory.create_for(entity, constructions)
  if not store then return end

  state().records[key(entity)] = {
    entity = entity,
    store = store,
    proxy = proxy,
    constructions = constructions,
    inventory_layout_version = common.inventory_layout_version or 3,
    repair_engine_version = REPAIR_ENGINE_VERSION,
    last_tick = game.tick,
    was_working = false
  }
end

local function get_store_inventory(record)
  if not (record and valid(record.store)) then return nil end
  local inv = record.store.get_inventory(defines.inventory.chest)
  return inv and inv.valid and inv or nil
end

local function return_kit(record, part, count, quality)
  count = count or common.repair_kits_per_step or 1
  if count <= 0 then return end

  local inv = get_store_inventory(record)
  local inserted = 0

  if inv then
    inserted = inv.insert{
      name = part.kit,
      count = count,
      quality = quality or "normal"
    }
  end

  local remainder = count - inserted
  if remainder > 0 and record and valid(record.entity) then
    record.entity.surface.spill_item_stack{
      position = record.entity.position,
      stack = {
        name = part.kit,
        count = remainder,
        quality = quality or "normal"
      },
      force = record.entity.force,
      enable_looted = true
    }
  end
end

local function destroy_part_burner(part)
  local burner_entity = part.repair_burner
  if valid(burner_entity) then
    burner_entity.disabled_by_script = true
    burner_entity.destroy()
  end
  part.repair_burner = nil
end

local function cancel_repair(record, part, refund)
  if refund then
    return_kit(
      record,
      part,
      part.repair_reserved_count or common.repair_kits_per_step or 1,
      part.repair_quality or "normal"
    )
  end

  destroy_part_burner(part)
  part.repair_in_progress = false
  part.repair_burn_started = false
  part.repair_reserved_count = nil
  part.repair_quality = nil
end

local function remove_record(entity)
  local maintenance = state()
  local id = key(entity)
  local record = maintenance.records[id]
  if not record then return end

  -- Preserve a kit reserved by an unfinished repair when the building is
  -- removed, matching the previous maintenance system's refund behavior.
  for _, part in ipairs(record.constructions or {}) do
    if part.repair_in_progress then
      cancel_repair(record, part, true)
    else
      destroy_part_burner(part)
    end
  end

  inventory.destroy(record)
  maintenance.records[id] = nil
  maintenance.active_repairs[id] = nil
end

local function working(entity)
  if not valid(entity) then return false end
  if entity.status == defines.entity_status.working then return true end

  -- Fluid devices do not expose a crafting status. Not every LuaEntity has
  -- a fluidbox property, so access it defensively before inspecting slots.
  local has_fluidbox, fluidbox = pcall(function()
    return entity.fluidbox
  end)

  if has_fluidbox and fluidbox then
    local has_fluid, active = pcall(function()
      for index = 1, #fluidbox do
        local fluid = entity.get_fluid(index)
        if fluid and fluid.amount and fluid.amount > 0.001 then
          return true
        end
      end
      return false
    end)

    if has_fluid and active then return true end
  end

  if entity.name == "stellar-starlight-collector" then
    return entity.surface.find_entities_filtered{
      name = "stellar-starlight-processor",
      position = entity.position,
      radius = 40
    }[1] ~= nil
  end

  return false
end

local function performance(record)
  local total_wear = 0
  for _, part in ipairs(record.constructions) do
    total_wear = total_wear + (part.wear or 0)
  end

  return math.max(
    common.performance_floor,
    1 - total_wear / (#record.constructions * 100)
  )
end

local function find_part_stack(inv, part)
  local first = part.inventory_slot_start or 1
  local last = first + (part.inventory_slot_count or #inv) - 1

  for slot_index = first, math.min(last, #inv) do
    local stack = inv[slot_index]
    if stack.valid_for_read and stack.name == part.kit then
      return stack
    end
  end

  return nil
end

local function create_burner(entity)
  local burner_entity = entity.surface.create_entity{
    name = BURNER_NAME,
    position = entity.position,
    force = entity.force,
    quality = "normal",
    create_build_effect_smoke = false,
    raise_built = false
  }

  if not valid(burner_entity) then return nil end

  burner_entity.destructible = false
  burner_entity.operable = false
  burner_entity.disabled_by_script = true
  return burner_entity
end

local function start_repair(record, part, inv)
  if (part.wear or 0) < common.repair_step_percent - 0.000001 then
    return false
  end

  local required = common.repair_kits_per_step or 1
  local stack = find_part_stack(inv, part)
  if not (stack and stack.valid_for_read and stack.count >= required) then
    return false
  end

  local burner_entity = create_burner(record.entity)
  if not valid(burner_entity) then return false end

  local burner = burner_entity.burner
  local fuel_inventory = burner and burner.inventory
  if not (fuel_inventory and fuel_inventory.valid) then
    burner_entity.destroy()
    return false
  end

  local quality = stack.quality and stack.quality.name or "normal"
  local inserted = fuel_inventory.insert{
    name = part.kit,
    count = required,
    quality = quality
  }

  if inserted ~= required then
    if inserted > 0 then
      fuel_inventory.remove{name = part.kit, count = inserted}
    end
    burner_entity.destroy()
    return false
  end

  -- The kit is now inside this construction's own native burner inventory.
  -- Its energy is consumed by Factorio; it is no longer a Lua repair timer.
  stack.count = stack.count - required
  part.repair_quality = quality
  part.repair_reserved_count = required
  part.repair_burner = burner_entity
  part.repair_burn_started = false
  part.repair_in_progress = true
  burner_entity.disabled_by_script = false
  return true
end

local function schedule_repairs(record)
  local inv = get_store_inventory(record)
  if not inv then return end

  local has_active = false
  for _, part in ipairs(record.constructions) do
    if part.repair_in_progress then
      has_active = true
    elseif start_repair(record, part, inv) then
      has_active = true
    end
  end

  local maintenance = state()
  local id = key(record.entity)

  if has_active then
    maintenance.active_repairs[id] = true
  else
    maintenance.active_repairs[id] = nil
  end
end

local function complete_repair(part)
  part.wear = math.max(
    0,
    (part.wear or 0) - common.repair_step_percent
  )

  destroy_part_burner(part)
  part.repair_in_progress = false
  part.repair_burn_started = false
  part.repair_reserved_count = nil
  part.repair_quality = nil
end

local function process_active_repairs()
  local maintenance = state()

  for id in pairs(maintenance.active_repairs) do
    local record = maintenance.records[id]

    if not (record and valid(record.entity)) then
      maintenance.active_repairs[id] = nil
    else
      local has_active = false

      for _, part in ipairs(record.constructions) do
        if part.repair_in_progress then
          local burner_entity = part.repair_burner

          if not valid(burner_entity) then
            -- Recover safely if the hidden burner disappeared unexpectedly.
            cancel_repair(record, part, true)
          else
            local burner = burner_entity.burner
            local currently_burning = burner and burner.currently_burning

            if currently_burning then
              part.repair_burn_started = true
              has_active = true
            elseif part.repair_burn_started then
              -- The engine finished consuming the kit's full fuel value.
              complete_repair(part)
            else
              -- The burner may need a few ticks to start its first burn.
              has_active = true
            end
          end
        end
      end

      record.performance = performance(record)

      if not has_active then
        maintenance.active_repairs[id] = nil
      end
    end
  end
end

local function return_legacy_reserved_kit(record, part)
  if not part.repair_in_progress then return end
  if valid(part.repair_burner) then return end

  return_kit(
    record,
    part,
    part.repair_reserved_count or common.repair_kits_per_step or 1,
    part.repair_quality or "normal"
  )

  part.repair_in_progress = false
  part.repair_burn_started = false
  part.repair_reserved_count = nil
  part.repair_quality = nil
end

local function migrate_repair_engine(record)
  if record.repair_engine_version == REPAIR_ENGINE_VERSION then
    return
  end

  for _, part in ipairs(record.constructions or {}) do
    -- Older saves used a timestamp-based repair. Return its reserved kit so
    -- the new native burner can consume it instead.
    return_legacy_reserved_kit(record, part)
    part.repair_progress = nil
    part.repair_started_tick = nil
    part.repair_burn_started = part.repair_burn_started == true
  end

  record.repair_engine_version = REPAIR_ENGINE_VERSION
end

local function ensure_record_layout(record)
  local expected_version = common.inventory_layout_version or 3
  local layout_changed =
    record.inventory_layout_version ~= expected_version
    or not (record.store and record.store.valid)

  if layout_changed then
    if not inventory.ensure(record) then return false end
  end

  migrate_repair_engine(record)
  return true
end

local function tick_record(record, now)
  local entity = record.entity
  if not valid(entity) then return false end
  if not ensure_record_layout(record) then return true end

  local previous_tick = record.last_tick or now
  local elapsed_ticks = math.max(1, now - previous_tick)
  record.last_tick = now

  local is_working = working(entity)
  record.was_working = is_working

  if is_working then
    local wear_delta =
      common.wear_per_working_hour * elapsed_ticks / 216000

    for _, part in ipairs(record.constructions) do
      part.wear = math.min(100, (part.wear or 0) + wear_delta)
    end
  end

  schedule_repairs(record)
  record.performance = performance(record)
  return true
end

local function get_burner_state(part)
  if not part.repair_in_progress or not valid(part.repair_burner) then
    return 0, "idle"
  end

  local burner = part.repair_burner.burner
  if not burner then return 0, "starting" end

  local currently_burning = burner.currently_burning
  if currently_burning then
    part.repair_burn_started = true
  end

  if not currently_burning then
    if part.repair_burn_started then
      return 1, "finishing"
    end
    return 0, "starting"
  end

  local item_prototype = currently_burning.name
  local total_energy = item_prototype and item_prototype.fuel_value or 0
  local remaining_energy = burner.remaining_burning_fuel or 0

  if total_energy <= 0 then return 0, "burning" end

  local progress = math.max(
    0,
    math.min(1, 1 - remaining_energy / total_energy)
  )

  return progress, "burning"
end

function M.get_record(entity)
  if not valid(entity) then return nil end

  local record = state().records[key(entity)]
  if record then
    ensure_record_layout(record)
  end
  return record
end

function M.check_repairs(entity)
  local record = M.get_record(entity)
  if not record then return false end

  schedule_repairs(record)
  record.performance = performance(record)
  return true
end

function M.get_burner_state(part)
  return get_burner_state(part)
end

function M.get_config(name)
  return configs[name]
end

function M.get_config_names()
  local names = {}
  for name in pairs(configs) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

function M.initialize()
  if not enabled() then return end
  local maintenance = state()
  maintenance.active_repairs = {}

  for _, surface in pairs(game.surfaces) do
    for name in pairs(configs) do
      for _, entity in pairs(surface.find_entities_filtered{name = name}) do
        if valid(entity) then
          local record = maintenance.records[key(entity)]

          if not record then
            create_record(entity)
          else
            ensure_record_layout(record)
            record.last_tick = record.last_tick or game.tick
            record.was_working = record.was_working == true
            record.performance = performance(record)

            for _, part in ipairs(record.constructions or {}) do
              if part.repair_in_progress and valid(part.repair_burner) then
                maintenance.active_repairs[key(entity)] = true
              end
            end
          end
        end
      end
    end
  end
end

function M.set_enabled(value)
  local maintenance = state()
  if not value then
    for _, record in pairs(maintenance.records) do
      for _, part in ipairs(record.constructions or {}) do
        if part.repair_in_progress then
          cancel_repair(record, part, true)
        else
          destroy_part_burner(part)
        end
      end
      -- Stop inserters from feeding kits while maintenance is disabled.
      -- The hidden store remains intact, preserving already delivered kits.
      if valid(record.proxy) then
        record.proxy.destroy()
      end
      record.proxy = nil
    end
    maintenance.active_repairs = {}
    return
  end
  M.initialize()
end

local function on_built(event)
  if not enabled() then return end
  local entity = event.created_entity or event.entity
  if valid(entity) and configs[entity.name] then
    create_record(entity)
  end
end

local function on_removed(event)
  if not enabled() then return end
  local entity = event.entity
  if valid(entity) and configs[entity.name] then
    remove_record(entity)
  end
end

local function chain_event(event_id, callback)
  if not event_id then return end

  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end

function M.register()
  local events = defines.events

  for _, id in ipairs({
    events.on_built_entity,
    events.on_robot_built_entity,
    events.on_space_platform_built_entity,
    events.script_raised_built,
    events.script_raised_revive
  }) do
    chain_event(id, on_built)
  end

  for _, id in ipairs({
    events.on_pre_player_mined_item,
    events.on_robot_pre_mined,
    events.on_entity_died
  }) do
    chain_event(id, on_removed)
  end

  -- Wear accumulation and repair completion are checked at this slow cadence.
  -- The fuel burn itself is simulated natively by Factorio between checks.
  script.on_nth_tick(common.tick_interval, function()
    if not enabled() then return end
    local now = game.tick

    for id, record in pairs(state().records) do
      if not tick_record(record, now) then
        state().records[id] = nil
        state().active_repairs[id] = nil
      end
    end

    process_active_repairs()
  end)
end

return M
