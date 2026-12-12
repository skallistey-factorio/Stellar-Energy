local common = require("config.maintenance.common")
local inventory = require("scripts.maintenance.inventory")

local M = {}
local configs = {}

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
      repair_progress = 0,
      repair_in_progress = false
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
    last_tick = game.tick,
    was_working = false
  }
end

local function remove_record(entity)
  local maintenance = state()
  local id = key(entity)
  local record = maintenance.records[id]
  if not record then return end

  inventory.destroy(record)
  maintenance.records[id] = nil
  maintenance.active_repairs[id] = nil
end

local function working(entity)
  if not (entity and entity.valid) then return false end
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

local function start_repair(part, inv, now)
  -- Ignore sub-percent wear: a repair starts only after a full configured
  -- repair step has accumulated.
  if (part.wear or 0) < common.repair_step_percent - 0.000001 then
    return false
  end

  local required = common.repair_kits_per_step
  local stack = find_part_stack(inv, part)
  if not (stack and stack.valid_for_read and stack.count >= required) then
    return false
  end

  part.repair_quality = stack.quality and stack.quality.name or "normal"
  part.repair_reserved_count = required
  stack.count = stack.count - required
  part.repair_in_progress = true
  part.repair_started_tick = now
  part.repair_progress = 0
  return true
end

local function schedule_repairs(record, now)
  local inv = record.store and record.store.valid
    and record.store.get_inventory(defines.inventory.chest)

  if not (inv and inv.valid) then return end

  local has_active = false
  for _, part in ipairs(record.constructions) do
    if part.repair_in_progress then
      has_active = true
    elseif start_repair(part, inv, now) then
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
  part.repair_in_progress = false
  part.repair_progress = 0
  part.repair_started_tick = nil
  part.repair_quality = nil
  part.repair_reserved_count = nil
end

local function process_active_repairs(now)
  local maintenance = state()
  local duration_ticks = math.max(
    1,
    (common.repair_duration_seconds or 10) * 60
  )

  for id in pairs(maintenance.active_repairs) do
    local record = maintenance.records[id]

    if not (record and record.entity and record.entity.valid) then
      maintenance.active_repairs[id] = nil
    else
      local has_active = false

      for _, part in ipairs(record.constructions) do
        if part.repair_in_progress then
          -- Heal legacy/incomplete repair records once. Without persisting
          -- this fallback tick, elapsed would remain zero forever.
          if not part.repair_started_tick then
            part.repair_started_tick =
              now - math.floor((part.repair_progress or 0) * duration_ticks)
          end

          local elapsed = math.max(0, now - part.repair_started_tick)
          local progress = math.min(1, elapsed / duration_ticks)

          if progress >= 1 then
            complete_repair(part)
          else
            part.repair_progress = progress
            has_active = true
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

local function ensure_record_layout(record, now, restore_repair_jobs)
  local expected_version = common.inventory_layout_version or 3
  local layout_changed =
    record.inventory_layout_version ~= expected_version
    or not (record.store and record.store.valid)

  if layout_changed then
    if not inventory.ensure(record) then return false end
  end

  -- This migration is needed once for old saves, or after configuration
  -- changes rebuild the active-repair index. Avoid looping over components
  -- during every two-tick GUI refresh once the record is current.
  if layout_changed or restore_repair_jobs then
    local duration_ticks = math.max(
      1,
      (common.repair_duration_seconds or 10) * 60
    )
    local has_active = false

    for _, part in ipairs(record.constructions or {}) do
      part.repair_progress = part.repair_progress or 0
      part.repair_in_progress = part.repair_in_progress == true

      if part.repair_in_progress then
        if not part.repair_started_tick then
          part.repair_started_tick =
            now - math.floor(part.repair_progress * duration_ticks)
        end
        has_active = true
      end
    end

    if has_active and record.entity and record.entity.valid then
      state().active_repairs[key(record.entity)] = true
    end
  end

  return true
end

local function tick_record(record, now)
  local entity = record.entity
  if not (entity and entity.valid) then return false end
  if not ensure_record_layout(record, now) then return true end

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

  schedule_repairs(record, now)
  record.performance = performance(record)
  return true
end

function M.get_display_wear(record, part, now)
  local wear = part.wear or 0

  if record and record.was_working and record.last_tick then
    local elapsed = math.max(0, (now or game.tick) - record.last_tick)
    wear = wear + common.wear_per_working_hour * elapsed / 216000
  end

  return math.min(100, wear)
end

function M.get_repair_progress(part, now)
  if not part.repair_in_progress then return 0 end

  local duration_ticks = math.max(
    1,
    (common.repair_duration_seconds or 10) * 60
  )
  local current_tick = now or game.tick

  -- Older saves may contain an active repair flag but no start tick.
  -- Initialize it once so the bar cannot remain stuck at zero forever.
  if not part.repair_started_tick then
    part.repair_started_tick =
      current_tick - math.floor((part.repair_progress or 0) * duration_ticks)
  end

  return math.max(
    0,
    math.min(1, (current_tick - part.repair_started_tick) / duration_ticks)
  )
end

local function on_built(event)
  local entity = event.created_entity or event.entity
  if entity and entity.valid and configs[entity.name] then
    create_record(entity)
  end
end

local function on_removed(event)
  local entity = event.entity
  if entity and entity.valid and configs[entity.name] then
    remove_record(entity)
  end
end

function M.initialize()
  local maintenance = state()
  maintenance.active_repairs = {}

  for _, surface in pairs(game.surfaces) do
    for name in pairs(configs) do
      for _, entity in pairs(surface.find_entities_filtered{name = name}) do
        if entity.valid then
          local record = maintenance.records[key(entity)]

          if not record then
            create_record(entity)
          else
            -- Reconfigure old hidden inventories and restore any unfinished
            -- repair cycle without losing its progress.
            ensure_record_layout(record, game.tick, true)
            record.last_tick = record.last_tick or game.tick
            record.was_working = record.was_working == true
            record.performance = performance(record)
          end
        end
      end
    end
  end
end

function M.get_record(entity)
  if not (entity and entity.valid) then return nil end

  local record = state().records[key(entity)]
  if record then
    ensure_record_layout(record, game.tick)
  end
  return record
end

-- Start any repairs that are ready on this building. This is called when its
-- maintenance panel opens and when that panel refreshes, so an inserted kit
-- does not have to wait for the global wear scan.
function M.check_repairs(entity)
  local record = M.get_record(entity)
  if not record then return false end

  schedule_repairs(record, game.tick)
  record.performance = performance(record)
  return true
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

function M.on_fast_tick()
  process_active_repairs(game.tick)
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

  -- Keep machine-state checks off the fast GUI/repair handler.
  script.on_nth_tick(common.tick_interval, function()
    local now = game.tick

    for id, record in pairs(state().records) do
      if not tick_record(record, now) then
        state().records[id] = nil
        state().active_repairs[id] = nil
      end
    end
  end)
end

return M
