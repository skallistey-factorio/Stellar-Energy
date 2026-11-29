local source = data.raw["fusion-reactor"] and data.raw["fusion-reactor"]["fusion-reactor"]
assert(source, "Stellar Energy requires the Space Age fusion-reactor prototype")

local reactor_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}
local graphics_path = "__stellar-energy__/graphics/entities/reactor/"
local TEST_PLATFORM_SIZE = 640
local TEST_PLATFORM_SCALE = 1.0

local levels = {
  { level = 1, max_temperature = 12000, power_input = "25MW", fuel = "stellar-plasma-fuel-mk1", fuel_categories = {"stellar-fusion-mk1"}, max_fluid_usage = 0.2845, health = 5000 },
  { level = 2, max_temperature = 14000, power_input = "100MW", fuel = "stellar-plasma-fuel-mk2", fuel_categories = {"stellar-fusion-mk2"}, max_fluid_usage = 1.2200, health = 6500 },
  { level = 3, max_temperature = 16000, power_input = "250MW", fuel = "stellar-plasma-fuel-mk3", fuel_categories = {"stellar-fusion-mk3"}, max_fluid_usage = 5.3420, health = 8500 },
  { level = 4, max_temperature = 18000, power_input = "500MW", fuel = "stellar-plasma-fuel-mk4", fuel_categories = {"stellar-fusion-mk4"}, max_fluid_usage = 23.7200, health = 11000 }
}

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

local function fluid_box(name, production_type, connections, volume)
  return {
    production_type = production_type,
    volume = volume,
    filter = name,
    pipe_covers = pipecoverspictures(),
    pipe_connections = connections
  }
end

local reactors = {}
for _, level in ipairs(levels) do
  local suffix = "mk" .. level.level
  local cold = "stellar-plasma-cold-" .. suffix
  local hot = "stellar-plasma-hot-" .. suffix
  local reactor = table.deepcopy(source)
  reactor.name = "stellar-plasma-reactor-" .. suffix
  reactor.icon = reactor_icons[level.level]
  reactor.icon_size = 128
  reactor.minable = {mining_time = 2, result = reactor.name}
  reactor.max_health = level.health
  reactor.collision_box = {{-9.9, -9.9}, {9.9, 9.9}}
  reactor.selection_box = {{-10, -10}, {10, 10}}
  reactor.tile_width = 20
  reactor.tile_height = 20
  reactor.fast_replaceable_group = "stellar-plasma-reactor"
  reactor.two_direction_only = false
  reactor.flags = table.deepcopy(reactor.flags or {})
  local rotatable_flag_present = false
  for _, flag in pairs(reactor.flags) do
    if flag == "not-rotatable" then rotatable_flag_present = true end
  end
  if not rotatable_flag_present then reactor.flags[#reactor.flags + 1] = "not-rotatable" end
  reactor.neighbour_connectable = nil
  reactor.neighbour_bonus = nil
  reactor.graphics_set = {
    structure = structure_for_level(level),
    render_layer = "object",
    default_fuel_glow_color = {0.2, 0.8, 1.0},
    use_fuel_glow_color = false,
    plasma_category = "stellar-plasma"
  }
  reactor.input_fluid_box = fluid_box(cold, "input", {
    -- Test platform: the actual left bottom pipe opening is near cell 5.
    {flow_direction = "input", direction = defines.direction.south, position = {-4.5, 9.5}}
  }, 2000)
  reactor.output_fluid_box = fluid_box(hot, "output", {
    -- Test platform: the actual right bottom pipe opening is near cell 15.
    {flow_direction = "output", direction = defines.direction.south, position = {4.5, 9.5}}
  }, 2000)
  reactor.energy_source = {type = "electric", usage_priority = "primary-input"}
  reactor.power_input = level.power_input
  reactor.max_fluid_usage = level.max_fluid_usage
  reactor.burner = {
    type = "burner",
    fuel_categories = level.fuel_categories,
    effectivity = 1,
    fuel_inventory_size = 1,
    emissions_per_minute = {pollution = 0},
    light_flicker = {color = {0.1, 0.7, 1.0}, minimum_intensity = 0, maximum_intensity = 0.12}
  }
  reactor.minimum_input_temperature = 300
  reactor.target_temperature = level.max_temperature
  reactor.maximum_input_temperature = 300
  reactor.water_reflection = nil
  reactors[#reactors + 1] = reactor
end

data:extend(reactors)