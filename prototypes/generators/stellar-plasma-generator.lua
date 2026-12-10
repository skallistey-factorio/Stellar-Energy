-- Stellar Plasma Generator.
-- Uses the vanilla steam-turbine prototype as a mechanical base, but
-- displays dedicated Stellar Energy artwork and consumes Stellar Plasma.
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

-- GeneratorPrototype uses a GeneratorPictureSet: each direction contains
-- a GeneratorPictures table with an Animation. The same static artwork is
-- supplied for all four directions. The repository PNG is 864x736 pixels
-- (verified from its PNG IHDR header); scale 1.0 keeps it pixel-for-pixel.
local function generator_picture()
  return {
    animation = {
      filename = "__stellar-energy__/graphics/Stellar Energy/Stellar Plasma Generator.png",
      priority = "high",
      width = 864,
      height = 736,
      frame_count = 1,
      line_length = 1,
      scale = 1.0,
      shift = {0, 0}
    }
  }
end

generator.pictures = {
  north = generator_picture(),
  east = generator_picture(),
  south = generator_picture(),
  west = generator_picture()
}

-- The source image is 864x736 pixels. At scale 1.0 and 32 pixels per
-- standard Factorio tile, the building footprint is 27x23 tiles.
generator.collision_box = {{-13.4, -11.4}, {13.4, 11.4}}
generator.selection_box = {{-13.5, -11.5}, {13.5, 11.5}}
generator.tile_width = 27
generator.tile_height = 23

-- Keep the inherited north/south fluid connections, moving them to the
-- perimeter of the new 27x23-tile footprint.
local fluid_box = table.deepcopy(source.fluid_box)
fluid_box.production_type = "input"
fluid_box.filter = "stellar-plasma"
fluid_box.volume = config.buffer_volume
for _, connection in ipairs(fluid_box.pipe_connections) do
  if connection.direction == defines.direction.north then
    connection.position = {0, -11}
  elseif connection.direction == defines.direction.south then
    connection.position = {0, 11}
  end
end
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
