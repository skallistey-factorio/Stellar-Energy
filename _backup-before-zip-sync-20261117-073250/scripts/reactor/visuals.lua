local visuals = {}

local CHECK_INTERVAL = 15
local MAX_FLUID_BOXES = 4
local REACTOR_PATTERN = "^stellar%-plasma%-reactor%-mk[1-4]$"
local CORE_VERTICAL_OFFSET = -0.9375 -- 30px upward at 32px per tile

local ANIMATIONS = {
  core = "stellar-energy-reactor-plasma-core"
}

local function is_reactor(entity)
  return entity and entity.valid and entity.type == "fusion-reactor" and entity.name:match(REACTOR_PATTERN) ~= nil
end

local function fluid_amount_by_name(entity, expected)
  for index = 1, MAX_FLUID_BOXES do
    local filter_ok, filter = pcall(function() return entity.get_fluid_filter(index) end)
    if filter_ok and filter and filter.name == expected then
      local fluid_ok, fluid = pcall(function() return entity.get_fluid(index) end)
      if fluid_ok and fluid then return fluid.amount, index end
      return 0, index
    end
  end
  return 0, nil
end

local function is_blocked(entity)
  local statuses = defines.entity_status or {}
  local status = entity.status
  return status == statuses.no_power
    or status == statuses.no_fuel
    or status == statuses.no_input_fluid
    or status == statuses.no_output_fluid
    or status == statuses.disabled
end

local function detect_state(entity, record)
  local suffix = entity.name:match("(mk[1-4])$")
  local cold_amount = fluid_amount_by_name(entity, "stellar-plasma-cold-" .. suffix)
  local hot_amount = fluid_amount_by_name(entity, "stellar-plasma-hot-" .. suffix)
  local previous_hot = record.hot_amount
  record.hot_amount = hot_amount

  if cold_amount <= 0 and hot_amount <= 0 then
    return "empty"
  end

  -- A working, active reactor with actual cold plasma in its input storage is
  -- converting plasma. Fuel or an already-filled output alone is not enough.
  local working = entity.active and not is_blocked(entity) and cold_amount > 0
  local hot_increased = previous_hot and hot_amount > previous_hot + 0.001
  if working and (hot_increased or entity.status == defines.entity_status.working) then
    return "generating"
  end
  return "idle"
end

local function destroy_object(object_id)
  if not object_id then return end
  local ok, object = pcall(function() return rendering.get_object_by_id(object_id) end)
  if ok and object and object.valid then object.destroy() end
end

local function clear_visuals(record)
  for _, object_id in pairs(record.render_ids or {}) do
    destroy_object(object_id)
  end
  record.render_ids = {}
end

local function draw_animation(entity, animation, render_layer)
  local ok, object = pcall(function()
    return rendering.draw_animation{
      animation = animation,
      target = {entity = entity, offset = {0, CORE_VERTICAL_OFFSET}},
      surface = entity.surface,
      -- The supplied reactor art has a fixed left/right port orientation;
      -- do not rotate or mirror the runtime overlay with the entity.
      x_scale = 1,
      y_scale = 1,
      render_layer = render_layer,
      animation_speed = 0.5
    }
  end)
  if ok and object and object.valid then return object.id end
  return nil
end

local function has_fuel(entity)
  local ok, inventory = pcall(function() return entity.get_fuel_inventory() end)
  if ok and inventory and inventory.valid then
    for _, count in pairs(inventory.get_contents()) do
      if count and count > 0 then return true end
    end
  end
  return entity.burner and entity.burner.currently_burning ~= nil
end

local function draw_state(entity)
  -- The core is centered on the reactor target, raised by CORE_VERTICAL_OFFSET,
  -- and rendered above the base chamber so its 128x128 frames stay inside the housing.
  return {core = draw_animation(entity, ANIMATIONS.core, "higher-object-above")}
end

local function objects_valid(record)
  for _, object_id in pairs(record.render_ids or {}) do
    local ok, object = pcall(function() return rendering.get_object_by_id(object_id) end)
    if not ok or not object or not object.valid then return false end
  end
  return record.render_ids and record.render_ids.core ~= nil
end

local function update_entity(entity)
  if not is_reactor(entity) or not entity.unit_number then return end
  local records = storage.stellar_energy_reactor_visuals
  local key = entity.unit_number
  local record = records[key]
  if not record then
    record = {entity = entity, state = nil, hot_amount = nil, render_ids = {}}
    records[key] = record
  end
  record.entity = entity
  if not has_fuel(entity) then
    clear_visuals(record)
    record.state = "hidden"
    return
  end
  local state = detect_state(entity, record)
  if record.state ~= state or not objects_valid(record) then
    clear_visuals(record)
    record.render_ids = draw_state(entity)
    record.state = state
  end
end

local function update_all()
  for key, record in pairs(storage.stellar_energy_reactor_visuals or {}) do
    if is_reactor(record.entity) then
      update_entity(record.entity)
    else
      clear_visuals(record)
      storage.stellar_energy_reactor_visuals[key] = nil
    end
  end
end

function visuals.rebuild()
  for _, record in pairs(storage.stellar_energy_reactor_visuals or {}) do
    clear_visuals(record)
  end
  storage.stellar_energy_reactor_visuals = {}
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered{type = "fusion-reactor"}) do
      if is_reactor(entity) then update_entity(entity) end
    end
  end
end

function visuals.register()
  storage.stellar_energy_reactor_visuals = storage.stellar_energy_reactor_visuals or {}
  script.on_nth_tick(CHECK_INTERVAL, update_all)
  script.on_event({
    defines.events.on_built_entity,
    defines.events.on_robot_built_entity,
    defines.events.script_raised_built,
    defines.events.on_entity_cloned
  }, function(event)
    local entity = event.entity or event.destination
    if is_reactor(entity) then update_entity(entity) end
  end)
end

return visuals
