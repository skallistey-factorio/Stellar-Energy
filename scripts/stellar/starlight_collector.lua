-- Restrict Starlight Collector to the registered permanent Stellar Station
-- and its dedicated upper-floor tile. The prototype buildability rule is a
-- first-pass space-foundation guard; this runtime check distinguishes the
-- actual Stellar Station from ordinary platforms in the same orbit.
local M = {}
local ITEM_NAME = "stellar-starlight-collector"
local ENTITY_NAME = "stellar-starlight-collector"
local STATION_NAME = "Stellar Station"
local ORBIT_NAME = "stellar-orbit"
local FLOOR_NAME = "stellar-station-foundation"

local function valid(object)
  return object and object.valid
end

local function is_registered_station(platform)
  if not valid(platform) or platform.name ~= STATION_NAME then return false end
  local location = platform.space_location
  if not valid(location) or location.name ~= ORBIT_NAME then return false end
  local registered = storage.stellar_energy_station_created
  return registered and registered[platform.force.index] == platform.index
end

local function has_complete_special_floor(entity)
  local surface = entity.surface
  if not valid(surface) then return false end
  local box = entity.bounding_box
  local left = math.floor(box.left_top.x + 0.0001)
  local top = math.floor(box.left_top.y + 0.0001)
  local right = math.ceil(box.right_bottom.x - 0.0001) - 1
  local bottom = math.ceil(box.right_bottom.y - 0.0001) - 1
  if (right - left + 1) ~= 32 or (bottom - top + 1) ~= 24 then return false end
  for x = left, right do
    for y = top, bottom do
      if surface.get_tile(x, y).name ~= FLOOR_NAME then return false end
    end
  end
  return true
end

local function refund_item(entity, event)
  local surface = entity.surface
  local position = {x = entity.position.x, y = entity.position.y}
  local force = entity.force
  local stack = event and event.stack
  local quality = valid(stack) and stack.valid_for_read and valid(stack.quality)
    and stack.quality.name or "normal"
  entity.destroy()
  if not valid(surface) then return end
  surface.spill_item_stack{
    position = position,
    stack = {name = ITEM_NAME, count = 1, quality = quality},
    force = force,
    enable_looted = true
  }
end

local function validate_built_entity(event)
  local entity = event and event.entity
  if not valid(entity) or entity.name ~= ENTITY_NAME then return end
  local platform = entity.surface and entity.surface.platform
  if is_registered_station(platform) and has_complete_special_floor(entity) then return end
  refund_item(entity, event)
end

local function validate_clone(event)
  local entity = event and event.destination
  if not valid(entity) or entity.name ~= ENTITY_NAME then return end
  local platform = entity.surface and entity.surface.platform
  if is_registered_station(platform) and has_complete_special_floor(entity) then return end
  entity.destroy()
end

local function chain_event(event_id, callback)
  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end

function M.register()
  chain_event(defines.events.on_space_platform_built_entity, validate_built_entity)
  chain_event(defines.events.on_built_entity, validate_built_entity)
  chain_event(defines.events.on_robot_built_entity, validate_built_entity)
  chain_event(defines.events.script_raised_built, validate_built_entity)
  chain_event(defines.events.script_raised_revive, validate_built_entity)
  chain_event(defines.events.on_entity_cloned, validate_clone)
end

return M
