-- Industrial steam generators for Plasma Power.
-- One generator replaces the corresponding bank of small plasma turbines.

local source = data.raw.generator and data.raw.generator["steam-turbine"]
assert(source, "Stellar Energy requires the base steam-turbine prototype")

local picture = "__stellar-energy__/graphics/entities/generator/generator.png"
local icon = "__base__/graphics/icons/steam-turbine.png"

local WIDTH = 480
local HEIGHT = 224
local SCALE = 1.0

-- Factorio tiles are 32x32 pixels. The image is 15x7 tiles.
-- The visible side-pipe centerline is at y=118.5 px; the sprite origin is y=112 px.
-- Therefore the port is offset by +6.5 px = +0.203125 tiles.
-- Horizontally, the pipe connection centers are 4 px inside the sprite edges.
local PIPE_X = 7.375
local PIPE_Y = 0.203125

-- Factorio steam: 0.2 kJ/(unit * degree), default 15 C.
-- At 500 C, each unit contains (500 - 15) * 0.2 kJ = 97 kJ.
-- 1 fluid unit/tick at 60 ticks/s therefore carries 5.82 MW.
local STEAM_ENERGY_PER_UNIT = (500 - 15) * 0.2 * 1000
local STEAM_POWER_PER_UNIT_PER_TICK = STEAM_ENERGY_PER_UNIT * 60

local levels = {
  {
    level = 1,
    power = "2GW",
    power_watts = 2000000000,
    health = 4000,
    turbine_count = 172
  },
  {
    level = 2,
    power = "10GW",
    power_watts = 10000000000,
    health = 5500,
    turbine_count = 430
  },
  {
    level = 3,
    power = "50GW",
    power_watts = 50000000000,
    health = 7500,
    turbine_count = 1074
  },
  {
    level = 4,
    power = "250GW",
    power_watts = 250000000000,
    health = 10000,
    turbine_count = 2685
  }
}

local function picture_animation()
  return {
    filename = picture,
    width = WIDTH,
    height = HEIGHT,
    frame_count = 1,
    line_length = 1,
    scale = SCALE,
    priority = "high"
  }
end

local function pictures()
  local function direction_picture()
    return {animation = picture_animation()}
  end

  -- The artwork is a fixed side-facing image. Rotation is disabled below;
  -- all four entries are still defined so the prototype has a complete set.
  return {
    north = direction_picture(),
    east = direction_picture(),
    south = direction_picture(),
    west = direction_picture()
  }
end

local function pipe_box(production_type, fluid_name, flow_direction, direction, x)
  return {
    production_type = production_type,
    volume = 10000,
    filter = fluid_name,
    pipe_covers = pipecoverspictures(),
    pipe_connections = {
      {
        flow_direction = flow_direction,
        direction = direction,
        position = {x, PIPE_Y}
      }
    }
  }
end

local generators = {}

for _, level in ipairs(levels) do
  local suffix = "mk" .. level.level
  local name = "stellar-plasma-generator-" .. suffix

  local generator = table.deepcopy(source)
  generator.name = name
  generator.icon = icon
  generator.icon_size = 64
  generator.minable = {mining_time = 2, result = name}
  generator.max_health = level.health

  generator.collision_box = {{-7.4, -3.4}, {7.4, 3.4}}
  generator.selection_box = {{-7.5, -3.5}, {7.5, 3.5}}
  generator.tile_width = 15
  generator.tile_height = 7
  generator.fast_replaceable_group = "stellar-plasma-generator"

  generator.flags = table.deepcopy(generator.flags or {})
  local has_not_rotatable = false
  for _, flag in pairs(generator.flags) do
    if flag == "not-rotatable" then
      has_not_rotatable = true
      break
    end
  end
  if not has_not_rotatable then
    generator.flags[#generator.flags + 1] = "not-rotatable"
  end

  generator.two_direction_only = false
  generator.show_fluid_visualization_when_in_cursor = true
  generator.water_reflection = nil
  generator.pictures = pictures()

  -- Steam 500 C enters from the left.
  generator.fluid_box = pipe_box(
    "input",
    "steam",
    "input",
    defines.direction.west,
    -PIPE_X
  )

  -- The generator condenses the spent steam back into 15 C water.
  -- Water leaves on the right and can be returned to the heater.
  generator.output_fluid_box = pipe_box(
    "output",
    "water",
    "output",
    defines.direction.east,
    PIPE_X
  )
  generator.spent_fluid = {
    name = "water",
    amount = 1,
    temperature = 15
  }

  generator.fluid_usage_per_tick =
    level.power_watts / STEAM_POWER_PER_UNIT_PER_TICK
  generator.max_power_output = level.power
  generator.maximum_temperature = 500
  generator.minimum_input_temperature = 500
  generator.maximum_input_temperature = 500
  generator.effectivity = 1
  generator.burns_fluid = false
  generator.scale_fluid_usage = true
  generator.destroy_non_fuel_fluid = false

  -- Hold enough fluid for several ticks of full-rate operation.
  local fluid_volume = math.max(
    10000,
    math.ceil(generator.fluid_usage_per_tick * 10)
  )
  generator.fluid_box.volume = fluid_volume
  generator.output_fluid_box.volume = fluid_volume

  generators[#generators + 1] = generator
end

data:extend(generators)
