-- Stellar Plasma Generator.
-- Uses the vanilla steam-turbine prototype and graphics, but consumes
-- the dedicated Stellar Plasma fluid and outputs electricity directly.
local source = data.raw.generator and data.raw.generator["steam-turbine"]
assert(source, "Stellar Energy requires the base steam-turbine prototype")

local balance = require("config.balance")
local config = balance.stellar_plasma_generator
local plasma = balance.stellar_plasma

local generator = table.deepcopy(source)
generator.name = "stellar-plasma-generator"
generator.icon = "__base__/graphics/icons/steam-turbine.png"
generator.icon_size = 64
generator.minable = {mining_time = 2, result = "stellar-plasma-generator"}
generator.max_health = config.health
generator.fast_replaceable_group = "stellar-plasma-generator"

-- Use dedicated Stellar Plasma Generator artwork.
generator.pictures = {
  layers = {
    {
      filename = "__stellar-energy__/graphics/Stellar Energy/Stellar Plasma Generator.png",
      priority = "high",
      width = 864,
      height = 736,
      scale = 0.25,
      shift = {0, 0}
    }
  }
}

local fluid_box = table.deepcopy(source.fluid_box)
fluid_box.production_type = "input"
fluid_box.filter = "stellar-plasma"
fluid_box.volume = config.buffer_volume
generator.fluid_box = fluid_box
generator.output_fluid_box = nil
generator.spent_fluid = nil

-- Energy stored in one unit of Stellar Plasma:
-- heat capacity × (working temperature - reference temperature).
local energy_per_unit =
  plasma.heat_capacity_joules_per_degree
  * (plasma.temperature - plasma.reference_temperature)

generator.fluid_usage_per_tick =
  config.power_watts / (energy_per_unit * 60)

generator.maximum_temperature = plasma.temperature
generator.minimum_input_temperature = plasma.temperature
generator.maximum_input_temperature = plasma.temperature
generator.effectivity = 1
generator.burns_fluid = false
generator.scale_fluid_usage = true
generator.destroy_non_fuel_fluid = false

generator.max_power_output = config.power
generator.energy_source = {
  type = "electric",
  usage_priority = "primary-output",
  output_flow_limit = config.power,
  buffer_capacity = "1GJ"
}

data:extend({generator})
