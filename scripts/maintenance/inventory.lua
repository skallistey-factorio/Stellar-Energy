local common = require("config.maintenance.common")

local M = {}

local SLOTS_PER_KIT = common.inventory_slots_per_kit or 1
local LAYOUT_VERSION = common.inventory_layout_version or 3

local function valid(entity)
  return entity and entity.valid
end

local function log_failure(message)
  log("[Stellar Energy] Maintenance inventory: " .. tostring(message))
end

local function create_store(entity)
  local store = entity.surface.create_entity{
    name = "stellar-maintenance-store-" .. entity.name,
    position = entity.position,
    force = entity.force,
    create_build_effect_smoke = false
  }

  if not valid(store) then return nil end

  store.destructible = false
  store.operable = false
  return store
end

local function create_proxy(entity, store)
  local proxy = entity.surface.create_entity{
    name = "stellar-maintenance-input-" .. entity.name,
    position = entity.position,
    direction = entity.direction,
    force = entity.force,
    create_build_effect_smoke = false
  }

  if not valid(proxy) then return nil end

  proxy.destructible = false
  proxy.operable = false
  proxy.proxy_target_entity = store
  proxy.proxy_target_inventory = defines.inventory.chest
  return proxy
end

local function destroy_old_proxies(record)
  if valid(record.proxy) then
    record.proxy.destroy()
  end
  record.proxy = nil

  for _, proxy in ipairs(record.proxies or {}) do
    if valid(proxy) then proxy.destroy() end
  end
  record.proxies = nil
end

local function get_inventory(store)
  if not valid(store) then return nil end
  local inv = store.get_inventory(defines.inventory.chest)
  return inv and inv.valid and inv or nil
end

local function read_contents(inv)
  local contents = {}
  if not (inv and inv.valid) then return contents end

  for index = 1, #inv do
    local stack = inv[index]
    if stack.valid_for_read then
      contents[#contents + 1] = {
        name = stack.name,
        count = stack.count,
        quality = stack.quality and stack.quality.name or "normal"
      }
    end
  end

  return contents
end

local function clear_inventory(inv)
  if not (inv and inv.valid) then return end
  for index = 1, #inv do
    local stack = inv[index]
    if stack.valid_for_read then stack.clear() end
  end
end

local function spill_remainder(store, item, count)
  if count <= 0 or not valid(store) then return end

  store.surface.spill_item_stack{
    position = store.position,
    stack = {
      name = item.name,
      count = count,
      quality = item.quality or "normal"
    },
    force = store.force,
    enable_looted = true
  }
end

local function assign_slot_ranges(constructions)
  local required_slots = #constructions * SLOTS_PER_KIT

  for index, part in ipairs(constructions) do
    part.inventory_slot_start = (index - 1) * SLOTS_PER_KIT + 1
    part.inventory_slot_count = SLOTS_PER_KIT
  end

  return required_slots
end

local function apply_filters(inv, constructions)
  if not (inv and inv.valid and inv.supports_filters()) then
    return false, "container inventory has no filter support; check inventory_type"
  end

  local required_slots = assign_slot_ranges(constructions)
  if #inv < required_slots then
    return false, "maintenance inventory is smaller than the six-slot layout"
  end

  for _, part in ipairs(constructions) do
    local slot_index = part.inventory_slot_start

    if not inv.set_filter(slot_index, {name = part.kit}) then
      return false, "could not set slot filter for " .. part.kit
    end
  end

  for slot_index = required_slots + 1, #inv do
    inv.set_filter(slot_index, nil)
  end

  return true
end

local function restore_contents(inv, contents)
  local remainder = {}

  for _, item in ipairs(contents or {}) do
    local inserted = inv.insert{
      name = item.name,
      count = item.count,
      quality = item.quality or "normal"
    }

    if inserted < item.count then
      remainder[#remainder + 1] = {
        name = item.name,
        count = item.count - inserted,
        quality = item.quality or "normal"
      }
    end
  end

  return remainder
end

local function bind_proxy(record, target_store)
  if valid(record.proxy) and not record.proxies then
    record.proxy.proxy_target_entity = target_store
    record.proxy.proxy_target_inventory = defines.inventory.chest
    return true
  end

  destroy_old_proxies(record)
  record.proxy = create_proxy(record.entity, target_store)
  return valid(record.proxy)
end

local function configure_record(record, constructions)
  if not (record and valid(record.entity)) then return false end

  constructions = constructions or record.constructions
  if not constructions or #constructions == 0 then return false end

  local required_slots = assign_slot_ranges(constructions)
  local old_store = record.store
  local old_inv = get_inventory(old_store)

  local needs_relayout =
    not old_inv
    or #old_inv ~= required_slots
    or record.inventory_layout_version ~= LAYOUT_VERSION

  if not needs_relayout then
    local ok, reason = apply_filters(old_inv, constructions)
    if not ok then
      log_failure(reason)
      return false
    end

    if not bind_proxy(record, old_store) then
      log_failure("could not bind existing inserter proxy")
      return false
    end

    record.constructions = constructions
    record.inventory_layout_version = LAYOUT_VERSION
    return true
  end

  -- Build and configure the replacement first. The old store and its items
  -- remain untouched unless the new filtered inventory and proxy are ready.
  local new_store = create_store(record.entity)
  if not valid(new_store) then
    log_failure("could not create replacement six-slot inventory")
    return false
  end

  local new_inv = get_inventory(new_store)
  local filters_ok, filter_error = apply_filters(new_inv, constructions)
  if not filters_ok then
    new_store.destroy()
    log_failure(filter_error)
    return false
  end

  local old_contents = read_contents(old_inv)
  local overflow = restore_contents(new_inv, old_contents)

  if not bind_proxy(record, new_store) then
    new_store.destroy()
    log_failure("could not rebind inserter proxy; old inventory was preserved")
    return false
  end

  -- Commit the migration only after the proxy points at the new filtered
  -- inventory. Overflow is returned as ground items rather than discarded.
  clear_inventory(old_inv)
  record.constructions = constructions
  record.store = new_store
  record.inventory_layout_version = LAYOUT_VERSION

  for _, item in ipairs(overflow) do
    spill_remainder(new_store, item, item.count)
  end

  if valid(old_store) and old_store ~= new_store then
    old_store.destroy()
  end

  return true
end

function M.create_for(entity, constructions)
  local store = create_store(entity)
  if not valid(store) then
    log_failure("could not create hidden inventory for " .. entity.name)
    return nil
  end

  local inv = get_inventory(store)
  local ok, reason = apply_filters(inv, constructions)
  if not ok then
    store.destroy()
    log_failure(reason)
    return nil
  end

  local proxy = create_proxy(entity, store)
  if not valid(proxy) then
    store.destroy()
    log_failure("could not create inserter proxy for " .. entity.name)
    return nil
  end

  return store, proxy
end

function M.ensure(record)
  return configure_record(record, record and record.constructions)
end

function M.destroy(record)
  if not record then return end

  destroy_old_proxies(record)

  if valid(record.store) then
    local inv = get_inventory(record.store)
    if inv then
      for index = 1, #inv do
        local stack = inv[index]
        if stack.valid_for_read then
          record.store.surface.spill_item_stack{
            position = record.store.position,
            stack = {
              name = stack.name,
              count = stack.count,
              quality = stack.quality and stack.quality.name or "normal"
            },
            force = record.store.force,
            enable_looted = true
          }
        end
      end
    end

    -- Return any kit reserved by an unfinished repair cycle.
    for _, part in ipairs(record.constructions or {}) do
      if part.repair_in_progress then
        record.store.surface.spill_item_stack{
          position = record.store.position,
          stack = {
            name = part.kit,
            count = part.repair_reserved_count or 1,
            quality = part.repair_quality or "normal"
          },
          force = record.store.force,
          enable_looted = true
        }
      end
    end

    record.store.destroy()
  end
end

return M
