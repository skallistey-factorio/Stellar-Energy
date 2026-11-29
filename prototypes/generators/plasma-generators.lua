-- ============================================================
-- STELLAR ENERGY
-- INDUSTRIAL STEAM GENERATORS MK1-MK4
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- Each generator level uses its own graphical image.
--
-- MK1: generator-1.png
-- MK2: generator-2.png
-- MK3: generator-3.png
-- MK4: generator-4.png
--
-- All generators are based on the vanilla steam-turbine prototype.
--
-- IMPORTANT:
-- Graphical settings are separated from mechanical settings.
-- Changing an image does not change generator performance.
--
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


-- ============================================================
-- 2. GRAPHICS SETTINGS
-- ============================================================

local graphics_path =
  "__stellar-energy__/graphics/entities/generator/"

local WIDTH = 480
local HEIGHT = 224
local SCALE = 1.0

-- Image priority.
local GRAPHICS_PRIORITY = "high"

-- Generator icons: MK1-MK4
local GENERATOR_ICONS = {
  [1] = "__stellar-energy__/graphics/icons/generator-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/generator-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/generator-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/generator-icon-mk4.png"
}

-- Each level has its own image.
-- To replace an image, change its filename here.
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
-- Do not change them when replacing graphics unless the
-- actual in-game pipe connections are intentionally redesigned.
--
-- Factorio tiles: 32 x 32 pixels.
--
-- PIPE_X = 7.375
-- PIPE_Y = 0.203125
--
-- Left:  Steam input (500 C)
-- Right: Water output (15 C)
-- ============================================================

local PIPE_X = 7.375
local PIPE_Y = 0.203125


-- ============================================================
-- 4. STEAM ENERGY CALCULATION
-- ============================================================
--
-- Factorio steam:
-- 0.2 kJ per unit per degree Celsius.
--
-- Reference temperature: 15 C
-- Working temperature: 500 C
--
-- Energy per steam unit:
-- (500 - 15) * 0.2 kJ = 97 kJ
--
-- Energy per unit per tick:
-- 97 kJ * 60 ticks = 5.82 MW
--
-- This calculation determines how much steam each generator
-- consumes to produce its configured electrical output.
--
-- Changing steam temperature requires reviewing this formula.
-- ============================================================

local STEAM_REFERENCE_TEMPERATURE = 15
local STEAM_WORKING_TEMPERATURE = 500
local STEAM_HEAT_CAPACITY = 0.2

local STEAM_ENERGY_PER_UNIT =
  (
    STEAM_WORKING_TEMPERATURE
    - STEAM_REFERENCE_TEMPERATURE
  )
  * STEAM_HEAT_CAPACITY
  * 1000

local STEAM_POWER_PER_UNIT_PER_TICK =
  STEAM_ENERGY_PER_UNIT * 60


-- ============================================================
-- 5. GENERATOR LEVEL SETTINGS
-- ============================================================
--
-- IMPORTANT SETTINGS FOR BALANCING:
--
-- power:
--   Maximum electrical output.
--
-- power_watts:
--   Numerical power output in watts.
--   MUST correspond to the value in power.
--
-- health:
--   Generator durability.
--
-- turbine_count:
--   Informational value. Not used in power calculations.
--
-- To balance generator performance, edit the values below.
-- ============================================================

local levels = {

  -- ----------------------------------------------------------
  -- MK1
  -- ----------------------------------------------------------

  {
    level = 1,

    -- ELECTRICITY OUTPUT:
    power = "2GW",
    power_watts = 2000000000,

    -- BUILDING HEALTH:
    health = 4000,

    turbine_count = 172
  },


  -- ----------------------------------------------------------
  -- MK2
  -- ----------------------------------------------------------

  {
    level = 2,

    -- ELECTRICITY OUTPUT:
    power = "10GW",
    power_watts = 10000000000,

    -- BUILDING HEALTH:
    health = 5500,

    turbine_count = 430
  },


  -- ----------------------------------------------------------
  -- MK3
  -- ----------------------------------------------------------

  {
    level = 3,

    -- ELECTRICITY OUTPUT:
    power = "50GW",
    power_watts = 50000000000,

    -- BUILDING HEALTH:
    health = 7500,

    turbine_count = 1074
  },


  -- ----------------------------------------------------------
  -- MK4
  -- ----------------------------------------------------------

  {
    level = 4,

    -- ELECTRICITY OUTPUT:
    power = "250GW",
    power_watts = 250000000000,

    -- BUILDING HEALTH:
    health = 10000,

    turbine_count = 2685
  }

}


-- ============================================================
-- 6. GRAPHICS GENERATION
-- ============================================================

local function picture_animation(level)

  local filename = GENERATOR_IMAGES[level.level]

  assert(
    filename,
    "Stellar Energy: missing generator image for MK"
      .. tostring(level.level)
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


local function pictures(level)

  local function direction_picture()
    return {
      animation = picture_animation(level)
    }
  end

  -- The artwork is fixed side-facing.
  -- Rotation is disabled for these generators.
  --
  -- All directions are defined to provide a complete
  -- graphics structure for the prototype.

  return {
    north = direction_picture(),
    east = direction_picture(),
    south = direction_picture(),
    west = direction_picture()
  }

end


-- ============================================================
-- 7. FLUID BOX GENERATION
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

    volume = 10000,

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
-- 8. GENERATOR PROTOTYPE CREATION
-- ============================================================

local generators = {}

for _, level in ipairs(levels) do

  local suffix = "mk" .. level.level

  local name =
    "stellar-plasma-generator-" .. suffix


  -- ----------------------------------------------------------
  -- Create prototype from vanilla steam turbine.
  -- ----------------------------------------------------------

  local generator = table.deepcopy(source)

  generator.name = name

  generator.icon = GENERATOR_ICONS[level.level]

  generator.icon_size = 128

  generator.minable = {
    mining_time = 2,
    result = name
  }

  generator.max_health = level.health


  -- ----------------------------------------------------------
  -- BUILDING GEOMETRY
  -- ----------------------------------------------------------
  --
  -- 15 x 7 tiles.
  -- These values must remain unchanged when changing graphics.
  -- ----------------------------------------------------------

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


  -- ----------------------------------------------------------
  -- ROTATION
  -- ----------------------------------------------------------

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


  -- ----------------------------------------------------------
  -- GRAPHICS
  -- ----------------------------------------------------------
  --
  -- Each level receives its own PNG.
  --
  -- MK1 -> generator-1.png
  -- MK2 -> generator-2.png
  -- MK3 -> generator-3.png
  -- MK4 -> generator-4.png
  --
  -- To change graphics dimensions, edit WIDTH, HEIGHT,
  -- and SCALE in section 2.
  -- ----------------------------------------------------------

  generator.show_fluid_visualization_when_in_cursor = true

  generator.water_reflection = nil

  generator.pictures = pictures(level)


  -- ==========================================================
  -- 9. STEAM INPUT
  -- ==========================================================
  --
  -- STEAM CONSUMPTION SETTINGS:
  --
  -- The actual consumption is calculated in section 10
  -- using power_watts and steam temperature.
  --
  -- To change the input fluid, temperature or connection,
  -- edit the relevant settings here.
  --
  -- Input:
  --   Fluid: steam
  --   Temperature: 500 C
  --   Position: left side
  -- ==========================================================

  generator.fluid_box = pipe_box(
    "input",
    "steam",
    "input",
    defines.direction.west,
    -PIPE_X
  )


  -- ==========================================================
  -- 10. WATER OUTPUT
  -- ==========================================================
  --
  -- SPENT FLUID SETTINGS:
  --
  -- Exhaust steam is condensed into water.
  --
  -- Output:
  --   Fluid: water
  --   Temperature: 15 C
  --   Position: right side
  --
  -- To change the returned fluid or its temperature,
  -- edit spent_fluid below.
  -- ==========================================================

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


  -- ==========================================================
  -- 11. STEAM CONSUMPTION / ELECTRICITY OUTPUT
  -- ==========================================================
  --
  -- IMPORTANT BALANCING SECTION.
  --
  -- ELECTRICITY OUTPUT:
  --   Controlled by level.power and level.power_watts.
  --
  -- STEAM CONSUMPTION:
  --   Automatically calculated from power_watts and
  --   STEAM_POWER_PER_UNIT_PER_TICK.
  --
  -- Increasing electrical output also increases steam demand.
  --
  -- Do not edit fluid_usage_per_tick manually unless you
  -- intentionally want to change the energy balance.
  --
  -- FORMULA:
  --
  -- fluid_usage_per_tick =
  --   electrical_output_watts / steam_power_per_unit_per_tick
  --
  -- ==========================================================

  generator.fluid_usage_per_tick =
    level.power_watts / STEAM_POWER_PER_UNIT_PER_TICK

  generator.max_power_output = level.power


  -- ==========================================================
  -- 12. TEMPERATURE SETTINGS
  -- ==========================================================
  --
  -- Required steam temperature: 500 C.
  --
  -- To change the operating temperature, also review
  -- the steam energy calculation in section 4.
  -- ==========================================================

  generator.maximum_temperature = STEAM_WORKING_TEMPERATURE

  generator.minimum_input_temperature =
    STEAM_WORKING_TEMPERATURE

  generator.maximum_input_temperature =
    STEAM_WORKING_TEMPERATURE


  -- ==========================================================
  -- 13. EFFICIENCY AND FLUID BEHAVIOUR
  -- ==========================================================

  generator.effectivity = 1

  generator.burns_fluid = false

  generator.scale_fluid_usage = true

  generator.destroy_non_fuel_fluid = false


  -- ==========================================================
  -- 14. FLUID BUFFER CAPACITY
  -- ==========================================================
  --
  -- Buffer holds approximately 10 ticks of full-rate
  -- fluid consumption, with a minimum volume of 10000.
  --
  -- This is calculated automatically.
  -- ==========================================================

  local fluid_volume = math.max(
    10000,
    math.ceil(generator.fluid_usage_per_tick * 10)
  )

  generator.fluid_box.volume = fluid_volume

  generator.output_fluid_box.volume = fluid_volume


  -- ----------------------------------------------------------
  -- Add completed generator prototype.
  -- ----------------------------------------------------------

  generators[#generators + 1] = generator

end


-- ============================================================
-- 15. REGISTER GENERATORS
-- ============================================================

data:extend(generators)

-- ============================================================
-- END OF STELLAR ENERGY GENERATORS
-- ============================================================