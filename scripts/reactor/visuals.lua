local visuals = {}

local balance = require("config.balance")
local hard_mode = require("scripts.plasma.hard_mode")

local CHECK_INTERVAL = 15
local REACTOR_PATTERN = "^stellar%-plasma%-reactor%-mk[1-4]$"

-- 20 pixels upward (Factorio: 32 pixels per tile).
-- The release archive used a decimal comma here; Lua requires a dot.
local CORE_VERTICAL_OFFSET = -0.625

local ANIMATIONS = {
  core = "stellar-energy-reactor-plasma-core"
}

local function is_reactor(entity)
  return entity
    and entity.valid
    and entity.type == "fusion-reactor"
    and entity.name:match(REACTOR_PATTERN) ~= nil
end

-- Returns the amount of the requested fluid inside the reactor.
local function fluid_amount_by_name(entity, expected)
  local ok, contents = pcall(function()
    return entity.get_fluid_contents()
  end)

  if not ok or not contents then
    return 0
  end

  return contents[expected] or 0
end

-- STRICT CONDITION:
-- 1. Cold plasma must be present.
-- 2. Burner fuel must actually be burning.
-- 3. Reactor must have the working status.
local function is_reactor_operating(entity)
  if balance.mode == "hard" then
    local core = hard_mode.get_core_entity(entity)
    if not (core and core.valid) then
      return false, "missing-hard-mode-core"
    end

    if core.status == defines.entity_status.working then
      return true, "working"
    end

    return false, "status-" .. tostring(core.status)
  end

  local suffix = entity.name:match("(mk[1-4])$")
  if not suffix then
    return false, "unknown-reactor-level"
  end

  -- Check cold plasma.
  local cold_amount = fluid_amount_by_name(
    entity,
    "stellar-plasma-cold-" .. suffix
  )

  if cold_amount <= 0 then
    return false, "no-cold-plasma"
  end

  -- Check actual fuel combustion.
  local burner_ok, is_burning = pcall(function()
    return entity.burner ~= nil
      and entity.burner.currently_burning ~= nil
  end)

  if not burner_ok or not is_burning then
    return false, "fuel-not-burning"
  end

  -- Check that the reactor is actually working.
  if entity.status ~= defines.entity_status.working then
    return false, "status-" .. tostring(entity.status)
  end

  return true, "working"
end

local function destroy_object(object_id)
  if not object_id then
    return
  end

  local ok, object = pcall(function()
    return rendering.get_object_by_id(object_id)
  end)

  if ok and object and object.valid then
    object.destroy()
  end
end

local function clear_visuals(record)
  for _, object_id in pairs(record.render_ids or {}) do
    destroy_object(object_id)
  end

  record.render_ids = {}
end

-- Creates the plasma animation attached to the reactor.
local function draw_animation(entity, animation, render_layer)
  local ok, object = pcall(function()
    return rendering.draw_animation{
      animation = animation,

      target = {
        entity = entity,
        offset = {0, CORE_VERTICAL_OFFSET}
      },

      surface = entity.surface,

      x_scale = 1,
      y_scale = 1,

      render_layer = render_layer,
      animation_speed = 0.5
    }
  end)

  if ok and object and object.valid then
    return object.id
  end

  if not ok then
    log(
      "Stellar Energy: failed to draw plasma core: "
      .. tostring(object)
    )
  end

  return nil
end

local function draw_core(entity)
  return {
    core = draw_animation(
      entity,
      ANIMATIONS.core,
      "higher-object-above"
    )
  }
end

local function objects_valid(record)
  if not record.render_ids or not record.render_ids.core then
    return false
  end

  local ok, object = pcall(function()
    return rendering.get_object_by_id(record.render_ids.core)
  end)

  return ok and object ~= nil and object.valid
end

local function update_entity(entity)
  if not is_reactor(entity) or not entity.unit_number then
    return
  end

  local records = storage.stellar_energy_reactor_visuals
  local key = entity.unit_number
  local record = records[key]

  if not record then
    record = {
      entity = entity,
      state = nil,
      render_ids = {}
    }

    records[key] = record
  end

  record.entity = entity

  -- Sphere is visible ONLY while both cold plasma and
  -- actual fuel combustion are present and the reactor works.
  local operating, reason = is_reactor_operating(entity)
  if record.last_diagnostic ~= reason then
    log("Stellar Energy: reactor " .. tostring(key) .. " visual condition: " .. tostring(reason))
    record.last_diagnostic = reason
  end

  if not operating then
    if record.state ~= "hidden" or next(record.render_ids or {}) then
      clear_visuals(record)
    end

    record.state = "hidden"
    return
  end

  -- Reactor is operating: create the sphere if necessary.
  if record.state ~= "working" or not objects_valid(record) then
    clear_visuals(record)

    record.render_ids = draw_core(entity)
    record.state = "working"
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
    for _, entity in pairs(
      surface.find_entities_filtered{
        type = "fusion-reactor"
      }
    ) do
      if is_reactor(entity) then
        update_entity(entity)
      end
    end
  end
end

function visuals.register()
  script.on_nth_tick(CHECK_INTERVAL, update_all)
  log("Stellar Energy: reactor visual handlers registered")

  script.on_event({
    defines.events.on_built_entity,
    defines.events.on_robot_built_entity,
    defines.events.script_raised_built,
    defines.events.on_entity_cloned
  }, function(event)
    local entity = event.entity or event.destination

    if is_reactor(entity) then
      update_entity(entity)
    end
  end)
end

visuals.is_reactor_operating = is_reactor_operating

return visuals
