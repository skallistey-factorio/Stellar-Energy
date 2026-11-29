
local source = data.raw.boiler and data.raw.boiler.boiler
assert(source, "Stellar Energy requires the base boiler prototype")

local heater_icons = {
  [1] = "__stellar-energy__/graphics/icons/heater-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/heater-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/heater-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/heater-icon-mk4.png"
}
local picture = "__stellar-energy__/graphics/entities/heater/plasma-heater.png"

local levels = {
  { level = 1, power = "2GW", hot_temperature = 12000, plasma_per_tick = 0.2845, health = 4000 },
  { level = 2, power = "10GW", hot_temperature = 14000, plasma_per_tick = 1.2200, health = 5500 },
  { level = 3, power = "50GW", hot_temperature = 16000, plasma_per_tick = 5.3420, health = 7500 },
  { level = 4, power = "250GW", hot_temperature = 18000, plasma_per_tick = 23.7200, health = 10000 }
}

local directions = {"north", "east", "south", "west"}

local HEATER_WIDTH = 480
local HEATER_HEIGHT = 320
local HEATER_SCALE = 1.0

local level_pictures = {
  [1] = "__stellar-energy__/graphics/entities/heater/heater-1.png",
  [2] = "__stellar-energy__/graphics/entities/heater/heater-2.png",
  [3] = "__stellar-energy__/graphics/entities/heater/heater-3.png",
  [4] = "__stellar-energy__/graphics/entities/heater/heater-4.png"
}

-- Pipe connection helper.
local function pipe_connection(flow_direction, direction, position)
  return {
    {
      flow_direction = flow_direction,
      direction = direction,
      position = position
    }
  }
end

local function big_picture(filename)
  return {
    filename = filename or picture,
    width = HEATER_WIDTH,
    height = HEATER_HEIGHT,
    scale = HEATER_SCALE,
    priority = "high"
  }
end

local heaters = {}

for _, level in ipairs(levels) do
  local suffix = "mk" .. level.level
  local hot = "stellar-plasma-hot-" .. suffix
  local cold = "stellar-plasma-cold-" .. suffix

  local heater = table.deepcopy(source)

  heater.name = "stellar-plasma-heater-" .. suffix
  heater.icon = heater_icons[level.level]
  heater.icon_size = 128
  heater.minable = {mining_time = 1.5, result = heater.name}
  heater.max_health = level.health

  heater.collision_box = {{-7.4, -4.9}, {7.4, 4.9}}
  heater.selection_box = {{-7.5, -5}, {7.5, 5}}

  heater.tile_width = 15
  heater.tile_height = 10
  heater.fast_replaceable_group = "stellar-plasma-heater"

  heater.flags = table.deepcopy(heater.flags or {})

  local rotatable_flag_present = false

  for _, flag in pairs(heater.flags) do
    if flag == "not-rotatable" then
      rotatable_flag_present = true
    end
  end

  if not rotatable_flag_present then
    heater.flags[#heater.flags + 1] = "not-rotatable"
  end

  heater.show_fluid_visualization_when_in_cursor = true

  -- =====================================================
  -- WATER INPUT
  -- West side, upper connection.
  -- Moved 5 pixels upward.
  -- =====================================================

  heater.fluid_box = {
    production_type = "input",
    volume = 10000,
    filter = "water",
    pipe_connections = pipe_connection(
      "input",
      defines.direction.west,
      {-7.375, -2.53125}
    )
  }

  -- =====================================================
  -- STEAM OUTPUT
  -- East side, upper connection.
  -- Temperature: 500 C.
  -- Moved 5 pixels upward.
  -- =====================================================

  heater.output_fluid_box = {
    production_type = "output",
    volume = 10000,
    filter = "steam",
    pipe_connections = pipe_connection(
      "output",
      defines.direction.east,
      {7.375, -2.53125}
    )
  }

  -- =====================================================
  -- PLASMA ENERGY SOURCE
  -- =====================================================

  heater.energy_source = {
    type = "fluid",

    -- HOT PLASMA INPUT
    -- West side, lower connection.
    -- Moved 10 pixels upward.

    fluid_box = {
      type = "input",
      volume = 10000,
      filter = hot,
      pipe_connections = pipe_connection(
        "input",
        defines.direction.west,
        {-7.375, 1.4375}
      )
    },

    -- COLD PLASMA OUTPUT
    -- East side, lower connection.
    -- Moved 10 pixels upward.

    output_fluid_box = {
      volume = 10000,
      filter = cold,
      pipe_connections = pipe_connection(
        "output",
        defines.direction.east,
        {7.375, 1.4375}
      )
    },

    effectivity = 1,
    burns_fluid = false,
    scale_fluid_usage = true,
    destroy_non_fuel_fluid = false,

    minimum_input_temperature = level.hot_temperature - 500,
    maximum_input_temperature = level.hot_temperature,

    fluid_usage_per_tick = level.plasma_per_tick,

    spent_fluid = {
      name = cold,
      amount = 1,
      temperature = 300
    }
  }

  -- =====================================================
  -- HEATER SETTINGS
  -- =====================================================

  heater.energy_consumption = level.power

  heater.mode = "output-to-separate-pipe"
  heater.target_temperature = 500

  heater.minimum_input_temperature = 15
  heater.maximum_input_temperature = 100

  heater.burning_cooldown = 0

  heater.fire_flicker_enabled = false
  heater.fire_glow_flicker_enabled = false

  heater.water_reflection = nil

  -- =====================================================
  -- GRAPHICS
  -- =====================================================

for _, direction in ipairs(directions) do
  if heater.pictures[direction] then
    heater.pictures[direction].structure = big_picture(level_pictures[level.level])
    heater.pictures[direction].fire = nil
    heater.pictures[direction].fire_glow = nil
  end
end

  heaters[#heaters + 1] = heater
end

data:extend(heaters)
