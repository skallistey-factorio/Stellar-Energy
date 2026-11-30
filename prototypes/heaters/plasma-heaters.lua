local source = data.raw.boiler and data.raw.boiler.boiler
assert(source, "Stellar Energy requires the base boiler prototype")

local balance = require("config.balance")

local heater_icons = {
  [1] = "__stellar-energy__/graphics/icons/heater-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/heater-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/heater-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/heater-icon-mk4.png"
}
local picture = "__stellar-energy__/graphics/entities/heater/plasma-heater.png"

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

for index, suffix in ipairs(balance.level_order) do
  local level = balance.heaters[suffix]
  local tier = balance.tiers[suffix]
  local hot = "stellar-plasma-hot-" .. suffix
  local cold = "stellar-plasma-cold-" .. suffix
  local steam = "stellar-steam-" .. suffix

  local heater = table.deepcopy(source)

  heater.name = "stellar-plasma-heater-" .. suffix
  heater.icon = heater_icons[index]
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
  -- =====================================================

  heater.fluid_box = {
    production_type = "input",
    volume = balance.plasma.heater_buffer_volume,
    filter = "water",
    pipe_connections = pipe_connection(
      "input",
      defines.direction.west,
      {-7.375, -2.53125}
    )
  }

  -- =====================================================
  -- STEAM OUTPUT (tier-specific steam)
  -- East side, upper connection.
  -- Temperature: per-tier from balance.steam.temperature
  -- =====================================================

  heater.output_fluid_box = {
    production_type = "output",
    volume = balance.plasma.heater_buffer_volume,
    filter = steam,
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

    fluid_box = {
      type = "input",
      volume = balance.plasma.heater_buffer_volume,
      filter = hot,
      pipe_connections = pipe_connection(
        "input",
        defines.direction.west,
        {-7.375, 1.4375}
      )
    },

    -- COLD PLASMA OUTPUT
    -- East side, lower connection.

    output_fluid_box = {
      volume = balance.plasma.heater_buffer_volume,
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

    minimum_input_temperature = tier.temperature - balance.plasma.temperature_margin,
    maximum_input_temperature = tier.temperature,

    -- Hot plasma consumption per tick: 10 units / 900 ticks = 0.0111...
    fluid_usage_per_tick = balance.plasma.heater_hot_plasma_per_tick,

    spent_fluid = {
      name = cold,
      amount = balance.plasma.heater_cold_plasma_return_per_tick / balance.plasma.heater_hot_plasma_per_tick, -- 1/10 = 0.1 per hot plasma unit
      temperature = balance.plasma.cold_temperature
    }
  }

  -- =====================================================
  -- HEATER SETTINGS
  -- =====================================================

  heater.energy_consumption = level.power

  heater.mode = "output-to-separate-pipe"
  heater.target_temperature = balance.steam.temperature[suffix]

  heater.minimum_input_temperature = balance.water.temperature
  heater.maximum_input_temperature = balance.water.heater_max_input

  heater.burning_cooldown = 0

  heater.fire_flicker_enabled = false
  heater.fire_glow_flicker_enabled = false

  heater.water_reflection = nil

  -- =====================================================
  -- GRAPHICS
  -- =====================================================

  for _, direction in ipairs(directions) do
    if heater.pictures[direction] then
      heater.pictures[direction].structure = big_picture(level_pictures[index])
      heater.pictures[direction].fire = nil
      heater.pictures[direction].fire_glow = nil
    end
  end

  heaters[#heaters + 1] = heater
end

data:extend(heaters)