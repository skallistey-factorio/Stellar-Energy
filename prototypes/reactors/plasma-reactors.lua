local balance = require("config.balance")

local reactor_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}
local graphics_path = "__stellar-energy__/graphics/entities/reactor/"
local TEST_PLATFORM_SIZE = 640
local TEST_PLATFORM_SCALE = 1.0

local function sprite(filename, extra)
  local result = {
    filename = graphics_path .. filename,
    width = TEST_PLATFORM_SIZE,
    height = TEST_PLATFORM_SIZE,
    scale = TEST_PLATFORM_SCALE,
    priority = "high"
  }
  if extra then
    for key, value in pairs(extra) do result[key] = value end
  end
  return result
end

local function structure_for_level(level)
  local sprite_filename = "reactor-base-no-plasma-coils.png"
  if level.level == 2 then
    sprite_filename = "reactor-base-no-plasma-coils-mk2.png"
  elseif level.level == 3 then
    sprite_filename = "reactor-base-no-plasma-coils-mk3.png"
  elseif level.level == 4 then
    sprite_filename = "reactor-base-no-plasma-coils-mk4.png"
  end
  local layers = { sprite(sprite_filename) }
  return {
    north = {layers = table.deepcopy(layers)},
    east = {layers = table.deepcopy(layers)},
    south = {layers = table.deepcopy(layers)},
    west = {layers = table.deepcopy(layers)},
  }
end

local function fluid_box(production_type, filter, volume, connections)
  return {
    production_type = production_type,
    volume = volume,
    filter = filter,
    pipe_covers = pipecoverspictures(),
    pipe_connections = connections
  }
end

-- Use assembling-machine as base since fusion-reactor enforces 1:1 fluid ratio
-- which cannot achieve the required 2000:10 (200:1) cold:hot plasma ratio.
local source = data.raw["assembling-machine"] and data.raw["assembling-machine"]["assembling-machine-3"]
assert(source, "Stellar Energy requires base assembling-machine-3 prototype")

local reactors = {}

for index, suffix in ipairs(balance.level_order) do
  local level = balance.reactors[suffix]
  local tier = balance.tiers[suffix]
  local cold = "stellar-plasma-cold-" .. suffix
  local hot = "stellar-plasma-hot-" .. suffix
  local fuel_category = "stellar-fusion-" .. suffix

  local reactor = table.deepcopy(source)
  reactor.name = "stellar-plasma-reactor-" .. suffix
  reactor.icon = reactor_icons[index]
  reactor.icon_size = 128
  reactor.minable = {mining_time = 2, result = reactor.name}
  reactor.max_health = level.health
  reactor.collision_box = {{-9.9, -9.9}, {9.9, 9.9}}
  reactor.selection_box = {{-10, -10}, {10, 10}}
  reactor.tile_width = 20
  reactor.tile_height = 20
  reactor.fast_replaceable_group = "stellar-plasma-reactor"
  reactor.flags = {"placeable-neutral", "player-creation", "not-rotatable"}
  reactor.crafting_categories = {"stellar-reactor-" .. suffix}
  reactor.crafting_speed = 1.0
  reactor.energy_source = {
    type = "electric",
    usage_priority = "primary-input",
    emissions_per_minute = {pollution = 0}
  }
  reactor.energy_usage = level.power_input
  reactor.module_slots = 0
  reactor.allowed_effects = {}
  reactor.graphics_set = {
    animation = {
      layers = structure_for_level({level = index}).north.layers
    },
    working_visualisations = {
      {
        animation = {
          filename = "__stellar-energy__/graphics/entities/reactor/plasma-core-sheet.png",
          width = 192,
          height = 192,
          frame_count = 32,
          line_length = 8,
          scale = 1.0,
          priority = "high",
          animation_speed = 0.5,
        },
        light = {
          intensity = 0.8,
          size = 30,
          color = {0.2, 0.8, 1.0},
        }
      }
    }
  }
  reactor.fluid_boxes = {
    -- Cold plasma input (left side)
    fluid_box("input", cold, balance.plasma.reactor_buffer_volume, {
      {flow_direction = "input", direction = defines.direction.west, position = {-10, 0}}
    }),
    -- Hot plasma output (right side)
    fluid_box("output", hot, balance.plasma.reactor_buffer_volume, {
      {flow_direction = "output", direction = defines.direction.east, position = {10, 0}}
    }),
    -- Fuel cell input (bottom) - handled via ingredient in recipe
  }
  reactor.fluid_boxes_off_when_no_fluid_recipe = false
  reactor.water_reflection = nil

  reactors[#reactors + 1] = reactor
end

data:extend(reactors)