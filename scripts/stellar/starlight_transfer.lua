-- Direct, bufferless internal starlight transfer between touching buildings.
-- One collector can feed one processor; one processor accepts one collector.
-- The collector beam reflects the state of the working connection, not the
-- amount accepted during an individual transfer tick.
local balance = require("config.balance")

local M = {}
local COLLECTOR = "stellar-starlight-collector"
local PROCESSOR = "stellar-starlight-processor"
local FLUID = "stellar-concentrated-starlight"
local BEAM_SPRITE = "stellar-starlight-collector-beam"
local SCAN_INTERVAL = 60
-- The processor collision box is intentionally 0.1 tile smaller on each
-- side than its visual/build footprint. Allow that clearance when deciding
-- whether the two buildings are physically adjacent.
local ADJACENCY_TOLERANCE = 0.11

local function valid(entity)
  return entity and entity.valid
end

local function overlaps_or_touches(a, b)
  local aa, bb = a.bounding_box, b.bounding_box
  local eps = 0.001
  local vertical_overlap = aa.left_top.y < bb.right_bottom.y - eps
    and aa.right_bottom.y > bb.left_top.y + eps
  local horizontal_overlap = aa.left_top.x < bb.right_bottom.x - eps
    and aa.right_bottom.x > bb.left_top.x + eps
  local touches_x = (math.abs(aa.right_bottom.x - bb.left_top.x) <= ADJACENCY_TOLERANCE
      or math.abs(bb.right_bottom.x - aa.left_top.x) <= ADJACENCY_TOLERANCE)
    and vertical_overlap
  local touches_y = (math.abs(aa.right_bottom.y - bb.left_top.y) <= ADJACENCY_TOLERANCE
      or math.abs(bb.right_bottom.y - aa.left_top.y) <= ADJACENCY_TOLERANCE)
    and horizontal_overlap
  return touches_x or touches_y
end

local function is_station(entity)
  local platform = entity.surface and entity.surface.platform
  if not valid(platform) or platform.name ~= "Stellar Station" then return false end
  local location = platform.space_location
  if not valid(location) or location.name ~= "stellar-orbit" then return false end
  local registered = storage.stellar_energy_station_created
  return registered and registered[platform.force.index] == platform.index
end

local function find_pairs(surface)
  local collectors = surface.find_entities_filtered{name = COLLECTOR}
  local processors = surface.find_entities_filtered{name = PROCESSOR}
  local used_processors = {}
  local pairs_found = {}

  for _, collector in pairs(collectors) do
    if valid(collector) and is_station(collector) then
      local best, best_distance
      for _, processor in pairs(processors) do
        if valid(processor) and not used_processors[processor.unit_number]
          and processor.force == collector.force and is_station(processor)
          and overlaps_or_touches(collector, processor) then
          local dx = collector.position.x - processor.position.x
          local dy = collector.position.y - processor.position.y
          local distance = dx * dx + dy * dy
          if not best_distance or distance < best_distance then
            best, best_distance = processor, distance
          end
        end
      end
      if best then
        used_processors[best.unit_number] = true
        pairs_found[#pairs_found + 1] = {collector = collector, processor = best}
      end
    end
  end
  return pairs_found
end

local function processor_has_room(processor)
  if not valid(processor) or processor.fluids_count < 1 then return false end

  local current = processor.get_fluid(1)
  if current and current.name ~= FLUID then return false end

  local capacity = processor.get_fluid_capacity(1)
  local amount = current and current.amount or 0
  return amount < capacity
end

local function transfer(pair, amount)
  local collector, processor = pair.collector, pair.processor
  if not valid(collector) or not valid(processor) or not processor_has_room(processor) then
    return
  end

  local current = processor.get_fluid(1)
  local temperature = current and current.temperature or 15
  processor.add_fluid(1, {
    name = FLUID,
    amount = amount,
    temperature = temperature
  })
end

local function set_beam(collector, enabled)
  -- Defensive initialization: older saves or a partial migration may not
  -- contain the rendering-object registry yet.
  storage.stellar_energy_collector_beams =
    storage.stellar_energy_collector_beams or {}
  local beams = storage.stellar_energy_collector_beams
  local unit_number = collector.unit_number
  local beam_id = beams[unit_number]
  local beam = beam_id and rendering.get_object_by_id(beam_id)

  if enabled then
    -- Keep the same render object between scans: the beam does not blink
    -- every second while the collector/processor connection remains active.
    if not beam or not beam.valid then
      beam = rendering.draw_sprite{
        sprite = BEAM_SPRITE,
        target = collector,
        surface = collector.surface,
        render_layer = "object",
        light_mode = "glow"
      }
      beams[unit_number] = beam.id
    end
  else
    if beam then beam.destroy() end
    beams[unit_number] = nil
  end
end

local function rebuild_surface(surface)
  if not valid(surface) then return end
  storage.stellar_energy_starlight_pairs =
    storage.stellar_energy_starlight_pairs or {}
  local pairs_by_collector = storage.stellar_energy_starlight_pairs

  -- Drop cached pairs belonging to this surface, then rebuild only this
  -- surface because a relevant building changed there.
  for collector_id, pair in pairs(pairs_by_collector) do
    if not valid(pair.collector) or pair.collector.surface == surface then
      if valid(pair.collector) then set_beam(pair.collector, false) end
      pairs_by_collector[collector_id] = nil
    end
  end

  for _, pair in ipairs(find_pairs(surface)) do
    pairs_by_collector[pair.collector.unit_number] = pair
  end
end

function M.refresh_all()
  storage.stellar_energy_starlight_pairs = {}
  for _, surface in pairs(game.surfaces) do
    if surface.valid then rebuild_surface(surface) end
  end
end

local function chain_event(event_id, callback)
  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end

local function on_entity_changed(event)
  local entity = event.created_entity or event.entity
  if not valid(entity) then return end
  if entity.name == COLLECTOR or entity.name == PROCESSOR then
    rebuild_surface(entity.surface)
  end
end

local function on_entity_removed(event)
  local entity = event.entity
  if not entity then return end
  local surface = event.surface or (entity.valid and entity.surface)
  if surface and surface.valid then rebuild_surface(surface) end
end

function M.register()
  storage.stellar_energy_collector_beams =
    storage.stellar_energy_collector_beams or {}
  storage.stellar_energy_starlight_pairs =
    storage.stellar_energy_starlight_pairs or {}

  local function built(event)
    on_entity_changed(event)
  end
  chain_event(defines.events.on_built_entity, built)
  chain_event(defines.events.on_robot_built_entity, built)
  chain_event(defines.events.on_space_platform_built_entity, built)
  chain_event(defines.events.script_raised_built, built)
  chain_event(defines.events.script_raised_revive, built)

  local function removed(event)
    local entity = event.entity
    if entity and (entity.name == COLLECTOR or entity.name == PROCESSOR) then
      on_entity_removed(event)
    end
  end
  chain_event(defines.events.on_player_mined_entity, removed)
  chain_event(defines.events.on_robot_mined_entity, removed)
  chain_event(defines.events.on_entity_died, removed)
  chain_event(defines.events.script_raised_destroy, removed)

  script.on_nth_tick(SCAN_INTERVAL, function()
    local rate = balance.starlight_transfer.units_per_second
    local active_collectors = {}
    local pairs_by_collector = storage.stellar_energy_starlight_pairs or {}

    -- The periodic work now touches only cached connected pairs.
    for collector_id, pair in pairs(pairs_by_collector) do
      local collector, processor = pair.collector, pair.processor
      if valid(collector) and valid(processor) then
        local can_work = processor_has_room(processor)
        set_beam(collector, can_work)
        if can_work then
          active_collectors[collector_id] = true
          transfer(pair, rate)
        end
      else
        pairs_by_collector[collector_id] = nil
      end
    end

    for unit_number, beam_id in pairs(storage.stellar_energy_collector_beams) do
      if not active_collectors[unit_number] then
        local beam = rendering.get_object_by_id(beam_id)
        if beam then beam.destroy() end
        storage.stellar_energy_collector_beams[unit_number] = nil
      end
    end
  end)
end

return M
