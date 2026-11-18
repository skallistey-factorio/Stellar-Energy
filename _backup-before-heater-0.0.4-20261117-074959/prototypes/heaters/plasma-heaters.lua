local source = data.raw.boiler and data.raw.boiler.boiler
assert(source, "Stellar Energy requires the base boiler prototype")

local icon = "__stellar-energy__/graphics/icons/plasma-heater.png"
local picture = "__stellar-energy__/graphics/entities/heater/plasma-heater.png"

local levels = {
  { level = 1, power = "2GW", hot_temperature = 12000, plasma_per_tick = 0.2845, health = 4000 },
  { level = 2, power = "10GW", hot_temperature = 14000, plasma_per_tick = 1.2200, health = 5500 },
  { level = 3, power = "50GW", hot_temperature = 16000, plasma_per_tick = 5.3420, health = 7500 },
  { level = 4, power = "250GW", hot_temperature = 18000, plasma_per_tick = 23.7200, health = 10000 }
}

local directions = {"north", "east", "south", "west"}

local function big_picture()
  return {filename = picture, width = 512, height = 512, scale = 0.5, priority = "high"}
end

local function connections(list)
  local result = {}
  for _, connection in ipairs(list) do
    result[#result + 1] = {
      flow_direction = connection.flow_direction,
      direction = connection.direction,
      position = connection.position
    }
  end
  return result
end

local heaters = {}
for _, level in ipairs(levels) do
  local suffix = "mk" .. level.level
  local hot = "stellar-plasma-hot-" .. suffix
  local cold = "stellar-plasma-cold-" .. suffix
  local heater = table.deepcopy(source)
  heater.name = "stellar-plasma-heater-" .. suffix
  heater.icon = icon
  heater.icon_size = 128
  heater.minable = {mining_time = 1.5, result = heater.name}
  heater.max_health = level.health
  heater.collision_box = {{-3.9, -3.9}, {3.9, 3.9}}
  heater.selection_box = {{-4, -4}, {4, 4}}
  heater.tile_width = 8
  heater.tile_height = 8
  heater.fast_replaceable_group = "stellar-plasma-heater"
  heater.show_fluid_visualization_when_in_cursor = true
  heater.fluid_box = {
    production_type = "input",
    volume = 10000,
    filter = "water",
    pipe_covers = pipecoverspictures(),
    pipe_connections = connections({
      {flow_direction = "input", direction = defines.direction.north, position = {0, -3.75}}
    })
  }
  heater.output_fluid_box = {
    production_type = "output",
    volume = 10000,
    filter = "steam",
    pipe_covers = pipecoverspictures(),
    pipe_connections = connections({
      {flow_direction = "output", direction = defines.direction.east, position = {3.75, 0}}
    })
  }
  heater.energy_source = {
    type = "fluid",
    fluid_box = {
      type = "input",
      volume = 10000,
      filter = hot,
      pipe_covers = pipecoverspictures(),
      pipe_connections = connections({
        {flow_direction = "input", direction = defines.direction.west, position = {-3.75, 0}}
      })
    },
    output_fluid_box = {
      volume = 10000,
      filter = cold,
      pipe_covers = pipecoverspictures(),
      pipe_connections = connections({
        {flow_direction = "output", direction = defines.direction.south, position = {0, 3.75}}
      })
    },
    effectivity = 1,
    burns_fluid = false,
    scale_fluid_usage = true,
    destroy_non_fuel_fluid = false,
    minimum_input_temperature = level.hot_temperature - 500,
    maximum_input_temperature = level.hot_temperature,
    fluid_usage_per_tick = level.plasma_per_tick,
    spent_fluid = {name = cold, amount = 1, temperature = 300}
  }
  heater.energy_consumption = level.power
  heater.mode = "output-to-separate-pipe"
  heater.target_temperature = 500
  heater.minimum_input_temperature = 15
  heater.maximum_input_temperature = 100
  heater.burning_cooldown = 0
  heater.fire_flicker_enabled = false
  heater.fire_glow_flicker_enabled = false
  heater.water_reflection = nil
  for _, direction in ipairs(directions) do
    if heater.pictures[direction] then
      heater.pictures[direction].structure = big_picture()
      heater.pictures[direction].fire = nil
      heater.pictures[direction].fire_glow = nil
    end
  end
  heaters[#heaters + 1] = heater
end

data:extend(heaters)
