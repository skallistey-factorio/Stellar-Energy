local common = require("config.maintenance.common")

local M = {}

local SLOTS_PER_KIT = common.inventory_slots_per_kit or 6
local LAYOUT_VERSION = common.inventory_layout_version or 2

local function valid(entity)
  return entity and entity.valid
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

local function snapshot_inventory(inv)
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
      stack.clear()
    end
  end

  return contents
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
    return false, "maintenance inventory does not support slot filters"
  end

  local required_slots = assign_slot_ranges(constructions)
  if #inv < required_slots then
    return false, "maintenance inventory is smaller than the filtered slot layout"
  end

  for _, part in ipairs(constructions) do
    local first = part.inventory_slot_start
    local last = first + part.inventory_slot_count - 1

    for slot_index = first, last do
      -- Omitting quality accepts this repair-kit item at any quality.
      if not inv.set_filter(slot_index, {name = part.kit}) then
        return false, "could not set maintenance filter for " .. part.kit
      end
    end
  end

  for slot_index = required_slots + 1, #inv do
    inv.set_filter(slot_index, nil)
  end

  return true
end

local function restore_contents(store, inv, contents)
  for _, item in ipairs(contents or {}) do
    local inserted = inv.insert{
      name = item.name,
      count = item.count,
      quality = item.quality or "normal"
    }

    -- This is a one-time migration fallback only: previous versions allowed
    -- mixed items. New inserter deliveries are rejected by the inventory filters.
    if inserted < item.count then
      spill_remainder(store, item, item.count - inserted)
    end
  end
end

local function bind_proxy(record)
  if valid(record.proxy) and not record.proxies then
    record.proxy.proxy_target_entity = record.store
    record.proxy.proxy_target_inventory = defines.inventory.chest
    return true
  end

  destroy_old_proxies(record)
  record.proxy = create_proxy(record.entity, record.store)
  return valid(record.proxy)
end

local function configure_record(record, constructions)
  if not (record and valid(record.entity)) then return false end

  constructions = constructions or record.constructions
  if not constructions or #constructions == 0 then return false end

  local required_slots = assign_slot_ranges(constructions)
  local old_store = record.store
  local old_inv = get_inventory(old_store)

  -- A previous version stored all six repair-kit types in six unfiltered
  -- slots. Rebuild that hidden store because each type now needs six private
  -- filtered slots (36 total), retaining and redistributing all valid kits.
  local needs_new_store = not old_inv or #old_inv < required_slots
  local target_store = old_store

  if needs_new_store then
    target_store = create_store(record.entity)
    if not valid(target_store) then return false end
  end

  local target_inv = get_inventory(target_store)
  if not target_inv then
    if needs_new_store and valid(target_store) then target_store.destroy() end
    return false
  end

  local needs_relayout =
    needs_new_store
    or record.inventory_layout_version ~= LAYOUT_VERSION

  local pending = {}
  if needs_relayout and old_inv then
    pending = snapshot_inventory(old_inv)
  end

  if needs_relayout then
    local ok, reason = apply_filters(target_inv, constructions)
    if not ok then
      if needs_new_store then target_store.destroy() end
      error("Stellar Energy maintenance inventory: " .. tostring(reason))
    end

    restore_contents(target_store, target_inv, pending)
  end

  record.constructions = constructions
  record.store = target_store
  record.inventory_layout_version = LAYOUT_VERSION

  if not bind_proxy(record) then
    if needs_new_store and valid(target_store) then
      -- Keep the original store intact if the inserter-facing proxy could
      -- not be rebound to the replacement inventory.
      record.store = old_store
      target_store.destroy()
      return false
    end
    return false
  end

  if needs_new_store and valid(old_store) then
    old_store.destroy()
  end

  return true
end

function M.create_for(entity, constructions)
  local store = create_store(entity)
  if not valid(store) then return nil end

  local inv = get_inventory(store)
  local ok, reason = apply_filters(inv, constructions)
  if not ok then
    store.destroy()
    error("Stellar Energy maintenance inventory: " .. tostring(reason))
  end

  local proxy = create_proxy(entity, store)
  if not valid(proxy) then
    store.destroy()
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
