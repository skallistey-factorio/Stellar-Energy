-- Direct, bufferless internal starlight transfer between touching buildings.
-- One collector can feed one processor; one processor accepts one collector.
local balance = require("config.balance")

local M = {}
local COLLECTOR = "stellar-starlight-collector"
local PROCESSOR = "stellar-starlight-processor"
local FLUID = "stellar-concentrated-starlight"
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

local function transfer(pair, amount)
  local processor = pair.processor
  if not valid(pair.collector) or not valid(processor) then return end
  -- Factorio 2.1 removed LuaEntity.fluidbox. Use the LuaEntity fluid
  -- storage methods instead. A storage tank exposes its first fluid storage
  -- through get_fluid/add_fluid.
  if processor.fluids_count < 1 then return end
  local current = processor.get_fluid(1)
  if current and current.name ~= FLUID then return end

  local temperature = current and current.temperature or 15
  processor.add_fluid(1, {
    name = FLUID,
    amount = amount,
    temperature = temperature
  })
end

function M.register()
  script.on_nth_tick(SCAN_INTERVAL, function()
    local rate = balance.starlight_transfer.units_per_second
    for _, surface in pairs(game.surfaces) do
      if surface.valid then
        for _, pair in pairs(find_pairs(surface)) do
          transfer(pair, rate)
        end
      end
    end
  end)
end

return M