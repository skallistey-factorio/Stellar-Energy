local common = require("config.maintenance.common")
local inventory = require("scripts.maintenance.inventory")
local M = {}
local configs = {}
local function add_config(c)
  configs[c.entity] = c
end
add_config(require("config.maintenance.starlight-collector"))
add_config(require("config.maintenance.starlight-processor"))
for _, c in ipairs(require("config.maintenance.starlight-transmission")) do add_config(c) end
add_config(require("config.maintenance.stellar-plasma-converter"))
add_config(require("config.maintenance.stellar-plasma-generator"))
for _, c in ipairs(require("config.maintenance.docking")) do add_config(c) end

local function state()
  storage.stellar_energy_maintenance = storage.stellar_energy_maintenance or {records = {}}
  return storage.stellar_energy_maintenance
end
local function key(entity) return entity.unit_number end
local function kit_name(entity_name, construction_id)
  return "stellar-repair-kit-" .. entity_name .. "-" .. construction_id
end
local function create_record(entity)
  local c = configs[entity.name]
  if not c or not entity.unit_number then return end
  local store, proxies = inventory.create_for(entity)
  if not store then return end
  local constructions = {}
  for i, part in ipairs(c.constructions) do
    constructions[i] = {id = part[1], name = part[2], material = part[3],
      kit = kit_name(entity.name, part[1]), wear = 0, stock = 0}
  end
  state().records[key(entity)] = {
    entity = entity, store = store, proxies = proxies,
    constructions = constructions, last_tick = game.tick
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
  -- a fluidbox property, so access it defensively before inspecting its slots.
  local has_fluidbox, fluidbox = pcall(function() return entity.fluidbox end)
  if has_fluidbox and fluidbox then
    local has_fluid, active = pcall(function()
      for i = 1, #fluidbox do
        local fluid = entity.get_fluid(i)
        if fluid and fluid.amount and fluid.amount > 0.001 then return true end
      end
      return false
    end)
    if has_fluid and active then return true end
  end
  if entity.name == "stellar-starlight-collector" then
    return entity.surface.find_entities_filtered{
      name = "stellar-starlight-processor", position = entity.position, radius = 40
    }[1] ~= nil
  end
  return false
end
local function performance(record)
  local total = 0
  for _, p in ipairs(record.constructions) do total = total + p.wear end
  return math.max(common.performance_floor, 1 - total / (#record.constructions * 100))
end
local function update_stock(record)
  if not (record.store and record.store.valid) then return end
  local inv = record.store.get_inventory(defines.inventory.chest)
  if not (inv and inv.valid) then return end
  for _, p in ipairs(record.constructions) do p.stock = 0 end
  for slot = 1, #inv do
    local stack = inv[slot]
    if stack.valid_for_read then
      for _, p in ipairs(record.constructions) do
        if stack.name == p.kit then
          p.stock = p.stock + stack.count
          break
        end
      end
      -- Reject any item that is not a repair kit for this building.
      local accepted = false
      for _, p in ipairs(record.constructions) do if stack.name == p.kit then accepted = true break end end
      if not accepted then
        local spill = {name = stack.name, count = stack.count, quality = stack.quality and stack.quality.name or "normal"}
        stack.clear()
        record.store.surface.spill_item_stack{
          position = record.store.position, stack = spill,
          force = record.store.force, enable_looted = true
        }
      end
    end
  end
end
local function repair(record)
  local inv = record.store and record.store.valid
    and record.store.get_inventory(defines.inventory.chest)
  if not (inv and inv.valid) then return end
  for i, p in ipairs(record.constructions) do
    if p.wear > 0 then
      local required = common.repair_kits_per_step
      local slot = inv.find_item_stack(p.kit)
      if slot and slot.valid_for_read and slot.count >= required then
        slot.count = slot.count - required
        p.wear = math.max(0, p.wear - common.repair_step_percent)
      end
    end
  end
end
local function tick_record(record)
  local entity = record.entity
  if not (entity and entity.valid) then return false end
  update_stock(record)
  if working(entity) then
    for _, p in ipairs(record.constructions) do
      p.wear = math.min(100, p.wear + common.wear_per_working_hour * common.tick_interval / 216000)
    end
  end
  repair(record)
  record.performance = performance(record)
  return true
end
local function on_built(event)
  local entity = event.created_entity or event.entity
  if entity and entity.valid and configs[entity.name] then create_record(entity) end
end
local function on_removed(event)
  local entity = event.entity
  if entity and entity.valid and configs[entity.name] then remove_record(entity) end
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
            -- Rebuild the inserter-facing proxy targets for saves that used
            -- the previous single proxy positioned in the building centre.
            inventory.ensure_proxies(record)
          end
        end
      end
    end
  end
end
function M.get_record(entity)
  return entity and entity.valid and state().records[key(entity)] or nil
end
function M.get_config(name) return configs[name] end
function M.get_config_names()
  local names = {}
  for name in pairs(configs) do names[#names + 1] = name end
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
  for _, id in ipairs({events.on_built_entity, events.on_robot_built_entity,
      events.on_space_platform_built_entity, events.script_raised_built,
      events.script_raised_revive}) do
    chain_event(id, on_built)
  end
  for _, id in ipairs({events.on_pre_player_mined_item, events.on_robot_pre_mined,
      events.on_entity_died}) do
    chain_event(id, on_removed)
  end
  script.on_nth_tick(common.tick_interval, function()
    for id, record in pairs(state().records) do
      if not tick_record(record) then state().records[id] = nil end
    end
  end)
end
return M
