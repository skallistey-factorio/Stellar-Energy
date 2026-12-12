local M = {}

local function valid(e)
  return e and e.valid
end

local function destroy_old_proxies(record)
  if valid(record.proxy) then record.proxy.destroy() end
  record.proxy = nil

  -- Remove perimeter proxies created by older versions.
  for _, proxy in ipairs(record.proxies or {}) do
    if valid(proxy) then proxy.destroy() end
  end
  record.proxies = nil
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

function M.create_for(entity)
  local name = "stellar-maintenance-store-" .. entity.name
  local store = entity.surface.create_entity{
    name = name,
    position = entity.position,
    force = entity.force,
    create_build_effect_smoke = false
  }
  if not valid(store) then return nil end

  store.destructible = false
  store.operable = false

  local proxy = create_proxy(entity, store)
  if not valid(proxy) then
    store.destroy()
    return nil
  end

  return store, proxy
end

function M.ensure_proxies(record)
  if not (record and valid(record.entity) and valid(record.store)) then
    return false
  end

  -- Current saves use one footprint-sized proxy at the building position.
  if valid(record.proxy) and not record.proxies then
    return true
  end

  -- Migrate older saves that used one oversized centre proxy or eight
  -- perimeter proxies. The new prototype exposes the complete footprint.
  destroy_old_proxies(record)
  record.proxy = create_proxy(record.entity, record.store)
  return valid(record.proxy)
end

function M.destroy(record)
  if not record then return end

  destroy_old_proxies(record)

  if valid(record.store) then
    local inv = record.store.get_inventory(defines.inventory.chest)
    if inv and inv.valid then
      for i = 1, #inv do
        local stack = inv[i]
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

    -- A kit removed from the store at the start of a repair remains reserved
    -- in the maintenance record. Return it if the building is mined or dies
    -- before the ten-second repair cycle completes.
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
