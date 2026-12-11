local M = {}
local function valid(e) return e and e.valid end
function M.create_for(entity, config)
  local name = "stellar-maintenance-store-" .. entity.name
  local store = entity.surface.create_entity{
    name = name, position = entity.position, force = entity.force,
    create_build_effect_smoke = false
  }
  if not valid(store) then return nil end
  store.destructible = false
  store.operable = false
  local proxy = entity.surface.create_entity{
    name = "stellar-maintenance-input-" .. entity.name,
    position = entity.position, force = entity.force,
    create_build_effect_smoke = false
  }
  if not valid(proxy) then store.destroy(); return nil end
  proxy.destructible = false
  proxy.operable = true
  -- ProxyContainer targets are runtime entity references, not prototype fields.
  proxy.proxy_target_entity = store
  proxy.proxy_target_inventory = defines.inventory.chest
  return store, proxy
end
function M.destroy(record)
  if record then
    if valid(record.proxy) then record.proxy.destroy() end
    if valid(record.store) then
      local inv = record.store.get_inventory(defines.inventory.chest)
      if inv and inv.valid then
        for i = 1, #inv do
          local stack = inv[i]
          if stack.valid_for_read then
            record.store.surface.spill_item_stack{
              position = record.store.position,
              stack = {name = stack.name, count = stack.count,
                quality = stack.quality and stack.quality.name or "normal"},
              force = record.store.force, enable_looted = true
            }
          end
        end
      end
      record.store.destroy()
    end
  end
end
return M
