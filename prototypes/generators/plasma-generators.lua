-- ============================================================
-- STELLAR ENERGY
-- INDUSTRIAL STEAM GENERATORS MK1-MK4
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- Each generator level uses its own graphical image and its own
-- tier-specific steam fluid (stellar-steam-mk1 through mk4).
-- All generators are based on the vanilla steam-turbine prototype.
--
-- Balance values (power, health, steam temperatures, steam energy)
-- come from config.balance. Steam consumption is DERIVED from the
-- configured electrical output and the steam energy constants; it is
-- never edited independently.
-- ============================================================


-- ============================================================
-- 1. BASE PROTOTYPE
-- ============================================================

local source = data.raw.generator
  and data.raw.generator["steam-turbine"]

assert(
  source,
  "Stellar Energy requires the base steam-turbine prototype"
)

local balance = require("config.balance")


-- ============================================================
-- 2. GRAPHICS SETTINGS
-- ============================================================

local graphics_path =
  "__stellar-energy__/graphics/entities/generator/"

local WIDTH = 480
local HEIGHT = 224
local SCALE = 1.0

local GRAPHICS_PRIORITY = "high"

local GENERATOR_ICONS = {
  [1] = "__stellar-energy__/graphics/icons/generator-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/generator-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/generator-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/generator-icon-mk4.png"
}

local GENERATOR_IMAGES = {
  [1] = "generator-1.png",
  [2] = "generator-2.png",
  [3] = "generator-3.png",
  [4] = "generator-4.png"
}


-- ============================================================
-- 3. PIPE CONNECTION POSITIONS
-- ============================================================
--
-- These coordinates correspond to the existing artwork.
-- Factorio tiles: 32 x 32 pixels.
-- Left:  Steam input.  Right: Water output.
-- ============================================================

local PIPE_X = 7.375
local PIPE_Y = 0.203125


-- ============================================================
-- 4. STEAM ENERGY (from config)
-- ============================================================
--
-- Steam energy per unit and power per unit per tick are derived in
-- config.balance from steam temperature, reference temperature and
-- heat capacity. Changing steam temperature in the config updates
-- the consumption automatically.
-- ============================================================


-- ============================================================
-- 5. GRAPHICS GENERATION
-- ============================================================

local function picture_animation(index)

  local filename = GENERATOR_IMAGES[index]

  assert(
    filename,
    "Stellar Energy: missing generator image for MK"
      .. tostring(index)
  )

  return {
    filename = graphics_path .. filename,

    width = WIDTH,
    height = HEIGHT,

    frame_count = 1,
    line_length = 1,

    scale = SCALE,
    priority = GRAPHICS_PRIORITY
  }

end


local function pictures(index)

  local function direction_picture()
    return {
      animation = picture_animation(index)
    }
  end

  return {
    north = direction_picture(),
    east = direction_picture(),
    south = direction_picture(),
    west = direction_picture()
  }

end


-- ============================================================
-- 6. FLUID BOX GENERATION
-- ============================================================

local function pipe_box(
  production_type,
  fluid_name,
  flow_direction,
  direction,
  x
)

  return {

    production_type = production_type,

    volume = balance.plasma.generator_min_buffer_volume,

    filter = fluid_name,

    pipe_covers = pipecoverspictures(),

    pipe_connections = {
      {
        flow_direction = flow_direction,

        direction = direction,

        position = {
          x,
          PIPE_Y
        }
      }
    }

  }

end


-- ============================================================
-- 7. GENERATOR PROTOTYPE CREATION
-- ============================================================

local generators = {}

for index, suffix in ipairs(balance.level_order) do

  local level = balance.generators[suffix]

  local name =
    "stellar-plasma-generator-" .. suffix

  local generator = table.deepcopy(source)

  generator.name = name

  generator.icon = GENERATOR_ICONS[index]

  generator.icon_size = 128

  generator.minable = {
    mining_time = 2,
    result = name
  }

  generator.max_health = level.health

  -- BUILDING GEOMETRY (15 x 7 tiles, fixed).

  generator.collision_box = {
    {-7.4, -3.4},
    {7.4, 3.4}
  }

  generator.selection_box = {
    {-7.5, -3.5},
    {7.5, 3.5}
  }

  generator.tile_width = 15
  generator.tile_height = 7

  generator.fast_replaceable_group =
    "stellar-plasma-generator"

  -- ROTATION (disabled).

  generator.flags =
    table.deepcopy(generator.flags or {})

  local has_not_rotatable = false

  for _, flag in pairs(generator.flags) do

    if flag == "not-rotatable" then
      has_not_rotatable = true
      break
    end

  end

  if not has_not_rotatable then
    generator.flags[#generator.flags + 1] =
      "not-rotatable"
  end

  generator.two_direction_only = false

  -- GRAPHICS.

  generator.show_fluid_visualization_when_in_cursor = true

  generator.water_reflection = nil

  generator.pictures = pictures(index)

  -- STEAM INPUT (left side) - TIER-SPECIFIC STEAM.
  local steam_name = "stellar-steam-" .. suffix

  generator.fluid_box = pipe_box(
    "input",
    steam_name,
    "input",
    defines.direction.west,
    -PIPE_X
  )

  -- WATER OUTPUT (right side, 15 C).

  generator.output_fluid_box = pipe_box(
    "output",
    "water",
    "output",
    defines.direction.east,
    PIPE_X
  )

  generator.spent_fluid = {
    name = "water",
    amount = balance.steam.generator_water_return_per_steam_unit, -- 0.01 water per steam unit
    temperature = balance.water.temperature
  }

  -- ==========================================================
  -- STEAM CONSUMPTION / ELECTRICITY OUTPUT
  -- ==========================================================
  --
  -- ELECTRICITY OUTPUT: level.power (string) and level.power_watts
  --   (derived in config.balance).
  --
  -- STEAM CONSUMPTION: derived from power_watts and the steam
  --   energy per unit per tick. Increasing output raises demand.
  --
  -- fluid_usage_per_tick =
  --   electrical_output_watts / steam_power_per_unit_per_tick
  -- ==========================================================

  generator.fluid_usage_per_tick =
    level.power_watts / balance.steam[suffix].power_per_unit_per_tick

  generator.max_power_output = level.power

  -- TEMPERATURE SETTINGS (from config).

  generator.maximum_temperature = balance.steam.temperature[suffix]

  generator.minimum_input_temperature =
    balance.steam.temperature[suffix]

  generator.maximum_input_temperature =
    balance.steam.temperature[suffix]

  -- EFFICIENCY AND FLUID BEHAVIOUR.

  generator.effectivity = 1

  generator.burns_fluid = false

  generator.scale_fluid_usage = true

  generator.destroy_non_fuel_fluid = false

  -- FLUID BUFFER CAPACITY (derived).

  local fluid_volume = math.max(
    balance.plasma.generator_min_buffer_volume,
    math.ceil(generator.fluid_usage_per_tick * balance.plasma.generator_buffer_ticks)
  )

  generator.fluid_box.volume = fluid_volume

  generator.output_fluid_box.volume = fluid_volume

  generators[#generators + 1] = generator

end


-- ============================================================
-- 8. REGISTER GENERATORS
-- ============================================================

data:extend(generators)