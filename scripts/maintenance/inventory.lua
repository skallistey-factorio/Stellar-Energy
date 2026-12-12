local M = {}

local function valid(e)
  return e and e.valid
end

local function proxy_positions(entity)
  local box = entity.bounding_box
  local left = box.left_top.x
  local top = box.left_top.y
  local right = box.right_bottom.x
  local bottom = box.right_bottom.y
  local x = entity.position.x
  local y = entity.position.y
  local offset = 0.5

  -- Inserters normally drop at the centre of the tile adjacent to a building.
  -- Put invisible proxy targets at all four sides and corners so any side can
  -- feed the same hidden inventory, regardless of the building's footprint.
  return {
    {left - offset, y},
    {right + offset, y},
    {x, top - offset},
    {x, bottom + offset},
    {left - offset, top - offset},
    {right + offset, top - offset},
    {left - offset, bottom + offset},
    {right + offset, bottom + offset}
  }
end

local function create_proxies(entity, store)
  local proxies = {}
  for _, position in ipairs(proxy_positions(entity)) do
    local proxy = entity.surface.create_entity{
      name = "stellar-maintenance-input-" .. entity.name,
      position = position,
      force = entity.force,
      create_build_effect_smoke = false
    }
    if not valid(proxy) then
      for _, created in ipairs(proxies) do
        if valid(created) then created.destroy() end
      end
      return nil
    end
    proxy.destructible = false
    proxy.operable = false
    proxy.proxy_target_entity = store
    proxy.proxy_target_inventory = defines.inventory.chest
    proxies[#proxies + 1] = proxy
  end
  return proxies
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

  local proxies = create_proxies(entity, store)
  if not proxies then
    store.destroy()
    return nil
  end
  return store, proxies
end

function M.ensure_proxies(record)
  if not (record and valid(record.entity) and valid(record.store)) then return false end
  local all_valid = record.proxies and #record.proxies == 8
  if all_valid then
    for _, proxy in ipairs(record.proxies) do
      if not valid(proxy) then all_valid = false break end
    end
  end
  if all_valid then return true end

  -- Migrate saves created with the old single, oversized proxy.
  if valid(record.proxy) then record.proxy.destroy() end
  if record.proxies then
    for _, proxy in ipairs(record.proxies) do
      if valid(proxy) then proxy.destroy() end
    end
  end
  record.proxy = nil
  record.proxies = create_proxies(record.entity, record.store)
  return record.proxies ~= nil
end

function M.destroy(record)
  if not record then return end
  if valid(record.proxy) then record.proxy.destroy() end
  if record.proxies then
    for _, proxy in ipairs(record.proxies) do
      if valid(proxy) then proxy.destroy() end
    end
  end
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
    record.store.destroy()
  end
end

return M
