local common = require("config.maintenance.common")
local inventory = require("scripts.maintenance.inventory")

local M = {}
local configs = {}

local function add_config(c)
  configs[c.entity] = c
end

add_config(require("config.maintenance.starlight-collector"))
add_config(require("config.maintenance.starlight-processor"))
for _, c in ipairs(require("config.maintenance.starlight-transmission")) do
  add_config(c)
end
add_config(require("config.maintenance.stellar-plasma-converter"))
add_config(require("config.maintenance.stellar-plasma-generator"))
for _, c in ipairs(require("config.maintenance.docking")) do
  add_config(c)
end

local function state()
  storage.stellar_energy_maintenance =
    storage.stellar_energy_maintenance or {records = {}}
  return storage.stellar_energy_maintenance
end

local function key(entity)
  return entity.unit_number
end

local function kit_name(entity_name, construction_id)
  return "stellar-repair-kit-" .. entity_name .. "-" .. construction_id
end

local function create_record(entity)
  local c = configs[entity.name]
  if not c or not entity.unit_number then return end

  local store, proxy = inventory.create_for(entity)
  if not store then return end

  local constructions = {}
  for i, part in ipairs(c.constructions) do
    constructions[i] = {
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

  state().records[key(entity)] = {
    entity = entity,
    store = store,
    proxy = proxy,
    constructions = constructions,
    last_tick = game.tick
  }
end

local function remove_record(entity)
  local r = state().records[key(entity)]
  if not r then return end
  inventory.destroy(r)
  state().records[key(entity)] = nil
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
      for i = 1, #fluidbox do
        local fluid = entity.get_fluid(i)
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
  local total = 0
  for _, part in ipairs(record.constructions) do
    total = total + part.wear
  end
  return math.max(
    common.performance_floor,
    1 - total / (#record.constructions * 100)
  )
end

local function update_stock(record)
  if not (record.store and record.store.valid) then return end
  local inv = record.store.get_inventory(defines.inventory.chest)
  if not (inv and inv.valid) then return end

  for _, part in ipairs(record.constructions) do
    part.stock = 0
  end

  for slot_index = 1, #inv do
    local stack = inv[slot_index]
    if stack.valid_for_read then
      local accepted = false

      for _, part in ipairs(record.constructions) do
        if stack.name == part.kit then
          part.stock = part.stock + stack.count
          accepted = true
          break
        end
      end

      -- Do not silently consume unrelated items sent by an inserter.
      if not accepted then
        local spill = {
          name = stack.name,
          count = stack.count,
          quality = stack.quality and stack.quality.name or "normal"
        }
        stack.clear()
        record.store.surface.spill_item_stack{
          position = record.store.position,
          stack = spill,
          force = record.store.force,
          enable_looted = true
        }
      end
    end
  end
end

local function start_repair(part, inv)
  -- Tiny fractional wear is deliberately ignored. A repair cycle starts
  -- only after one full configured repair step has accumulated.
  if part.wear < common.repair_step_percent - 0.000001 then return end

  local required = common.repair_kits_per_step
  local stack = inv.find_item_stack(part.kit)
  if not (stack and stack.valid_for_read and stack.count >= required) then
    return
  end

  part.repair_quality = stack.quality and stack.quality.name or "normal"
  part.repair_reserved_count = required
  stack.count = stack.count - required
  part.repair_in_progress = true
  part.repair_progress = 0
end

local function repair(record, elapsed_ticks)
  local inv = record.store and record.store.valid
    and record.store.get_inventory(defines.inventory.chest)

  if not (inv and inv.valid) then return end

  local duration_ticks = math.max(
    1,
    (common.repair_duration_seconds or 10) * 60
  )

  for _, part in ipairs(record.constructions) do
    part.repair_progress = part.repair_progress or 0
    part.repair_in_progress = part.repair_in_progress == true

    if part.repair_in_progress then
      part.repair_progress = math.min(
        1,
        part.repair_progress + elapsed_ticks / duration_ticks
      )

      if part.repair_progress >= 1 then
        part.wear = math.max(
          0,
          part.wear - common.repair_step_percent
        )
        part.repair_in_progress = false
        part.repair_progress = 0
        part.repair_quality = nil
        part.repair_reserved_count = nil
      end
    else
      part.repair_progress = 0
      start_repair(part, inv)
    end
  end
end

local function tick_record(record, now)
  local entity = record.entity
  if not (entity and entity.valid) then return false end

  local elapsed_ticks = math.max(1, now - (record.last_tick or now))
  record.last_tick = now

  if working(entity) then
    local wear_delta =
      common.wear_per_working_hour * elapsed_ticks / 216000

    for _, part in ipairs(record.constructions) do
      part.wear = math.min(100, part.wear + wear_delta)
    end
  end

  repair(record, elapsed_ticks)
  update_stock(record)
  record.performance = performance(record)
  return true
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
  local s = state()

  for _, surface in pairs(game.surfaces) do
    for name in pairs(configs) do
      for _, entity in pairs(surface.find_entities_filtered{name = name}) do
        if entity.valid then
          local record = s.records[key(entity)]

          if not record then
            create_record(entity)
          else
            -- Migrate inventory proxies and repair progress fields in existing
            -- saves without resetting already accumulated wear or progress.
            inventory.ensure_proxies(record)

            for _, part in ipairs(record.constructions or {}) do
              part.repair_progress = part.repair_progress or 0
              part.repair_in_progress = part.repair_in_progress == true
            end

            record.last_tick = record.last_tick or game.tick
          end
        end
      end
    end
  end
end

function M.get_record(entity)
  return entity and entity.valid and state().records[key(entity)] or nil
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

  -- 50 ticks is reserved for maintenance; do not share the 60-tick handler
  -- used by the docking and starlight-transfer systems.
  script.on_nth_tick(common.tick_interval, function()
    local now = game.tick
    for id, record in pairs(state().records) do
      if not tick_record(record, now) then
        state().records[id] = nil
      end
    end
  end)
end

return M
