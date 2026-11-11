local source = data.raw["fusion-reactor"] and data.raw["fusion-reactor"]["fusion-reactor"]
assert(source, "Stellar Energy requires the Space Age fusion-reactor prototype")

local reactor_icon = "__stellar-energy__/graphics/icons/reactor.png"
local graphics_path = "__stellar-energy__/graphics/entities/reactor/"

local levels = {
  { level = 1, max_temperature = 12000, power_input = "25MW", fuel = "stellar-plasma-fuel-mk1", fuel_categories = {"stellar-fusion-mk1"}, max_fluid_usage = 0.2845, health = 5000 },
  { level = 2, max_temperature = 14000, power_input = "100MW", fuel = "stellar-plasma-fuel-mk2", fuel_categories = {"stellar-fusion-mk2"}, max_fluid_usage = 1.2200, health = 6500 },
  { level = 3, max_temperature = 16000, power_input = "250MW", fuel = "stellar-plasma-fuel-mk3", fuel_categories = {"stellar-fusion-mk3"}, max_fluid_usage = 5.3420, health = 8500 },
  { level = 4, max_temperature = 18000, power_input = "500MW", fuel = "stellar-plasma-fuel-mk4", fuel_categories = {"stellar-fusion-mk4"}, max_fluid_usage = 23.7200, health = 11000 }
}

local function sprite(filename, extra)
  local result = {
    filename = graphics_path .. filename,
    width = 384,
    height = 384,
    scale = 0.72,
    priority = "high"
  }
  if extra then
    for key, value in pairs(extra) do result[key] = value end
  end
  return result
end

local function structure()
  local layers = {
    sprite("shadow.png", {draw_as_shadow = true}),
    sprite("base-back.png"),
    sprite("auxiliary-tanks.png"),
    sprite("plasma-sheet.png", {
      line_length = 8,
      frame_count = 32,
      animation_speed = 0.5,
      draw_as_glow = true,
      blend_mode = "additive"
    }),
    -- The steel coil layer intentionally follows the plasma layer so the
    -- front yokes occlude the core and keep it visually inside the chamber.
    sprite("coils.png"),
    -- The four side auxiliary tanks come from auxiliary-tanks.png; the lower
    -- center protective guard remains in base-front.png.
    sprite("base-front.png"),
    sprite("coils-glow-sheet.png", {
      width = 384,
      height = 384,
      line_length = 8,
      frame_count = 16,
      animation_speed = 0.5,
      draw_as_glow = true,
      blend_mode = "additive"
    })
  }
  return {
    north = {layers = table.deepcopy(layers)},
    east = {layers = table.deepcopy(layers)},
    south = {layers = table.deepcopy(layers)},
    west = {layers = table.deepcopy(layers)}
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
  reactor.icon = reactor_icon
  reactor.icon_size = 128
  reactor.minable = {mining_time = 2, result = reactor.name}
  reactor.max_health = level.health
  reactor.collision_box = {{-4.9, -4.9}, {4.9, 4.9}}
  reactor.selection_box = {{-5, -5}, {5, 5}}
  reactor.tile_width = 10
  reactor.tile_height = 10
  reactor.fast_replaceable_group = "stellar-plasma-reactor"
  reactor.two_direction_only = false
  reactor.neighbour_connectable = nil
  reactor.neighbour_bonus = nil
  reactor.graphics_set = {
    structure = structure(),
    render_layer = "object",
    default_fuel_glow_color = {0.2, 0.8, 1.0},
    use_fuel_glow_color = false,
    plasma_category = "stellar-plasma"
  }
  reactor.input_fluid_box = fluid_box(cold, "input", {
    {flow_direction = "input", direction = defines.direction.west, position = {-4.5, -2.5}},
    {flow_direction = "input", direction = defines.direction.west, position = {-4.5, 2.5}},
    {flow_direction = "input", direction = defines.direction.east, position = {4.5, -2.5}},
    {flow_direction = "input", direction = defines.direction.east, position = {4.5, 2.5}}
  }, 2000)
  reactor.output_fluid_box = fluid_box(hot, "output", {
    {flow_direction = "output", direction = defines.direction.north, position = {-2.5, -4.5}},
    {flow_direction = "output", direction = defines.direction.north, position = {2.5, -4.5}},
    {flow_direction = "output", direction = defines.direction.south, position = {-2.5, 4.5}},
    {flow_direction = "output", direction = defines.direction.south, position = {2.5, 4.5}}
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
