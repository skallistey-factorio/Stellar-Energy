local fusion_source = data.raw["fusion-reactor"]
  and data.raw["fusion-reactor"]["fusion-reactor"]
local assembler_source = data.raw["assembling-machine"]
  and data.raw["assembling-machine"]["assembling-machine-3"]

assert(fusion_source, "Stellar Energy requires the Space Age fusion-reactor prototype")
assert(assembler_source, "Stellar Energy Hard Mode requires assembling-machine-3")

local balance = require("config.balance")

local reactor_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}
local graphics_path = "__stellar-energy__/graphics/entities/reactor/"
local TEST_PLATFORM_SIZE = 640
local TEST_PLATFORM_SCALE = 1.0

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

  local layers = {sprite(sprite_filename)}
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

local function reactor_pipe_connections()
  return {
    input = {
      {flow_direction = "input", direction = defines.direction.south, position = {-4.5, 9.5}}
    },
    output = {
      {flow_direction = "output", direction = defines.direction.south, position = {4.5, 9.5}}
    }
  }
end

local function make_visible_reactor(index, suffix, level, tier)
  local cold = "stellar-plasma-cold-" .. suffix
  local hot = "stellar-plasma-hot-" .. suffix
  local connections = reactor_pipe_connections()
  local reactor = table.deepcopy(fusion_source)

  reactor.name = "stellar-plasma-reactor-" .. suffix
  reactor.icon = reactor_icons[index]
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
    if flag == "not-rotatable" then
      rotatable_flag_present = true
      break
    end
  end
  if not rotatable_flag_present then
    reactor.flags[#reactor.flags + 1] = "not-rotatable"
  end

  reactor.neighbour_connectable = nil
  reactor.neighbour_bonus = nil
  reactor.graphics_set = {
    structure = structure_for_level({level = index}),
    render_layer = "object",
    default_fuel_glow_color = {0.2, 0.8, 1.0},
    use_fuel_glow_color = false,
    plasma_category = "stellar-plasma"
  }

  local input_connections = connections.input
  local output_connections = connections.output

  if balance.mode == "hard" then
    -- The visible reactor remains a fusion-reactor for save compatibility
    -- and keeps its existing artwork/GUI identity. In Hard Mode its native
    -- conversion is disconnected; the hidden recipe core handles the
    -- actual 2000 -> 10 conversion.
    input_connections = {}
    output_connections = {}
    -- Keep the original positive power requirement for prototype validity;
    -- the shell cannot operate because its native fluid connections are off.
    reactor.power_input = level.power_input
    reactor.max_fluid_usage = balance.reactor_max_fluid_usage(suffix)
    reactor.flags[#reactor.flags + 1] = "hide-alt-info"
  else
    reactor.power_input = level.power_input
    reactor.max_fluid_usage = balance.reactor_max_fluid_usage(suffix)
  end

  reactor.input_fluid_box = fluid_box(
    cold,
    "input",
    input_connections,
    balance.plasma.reactor_buffer_volume
  )
  reactor.output_fluid_box = fluid_box(
    hot,
    "output",
    output_connections,
    balance.plasma.reactor_buffer_volume
  )

  reactor.energy_source = {type = "electric", usage_priority = "primary-input"}
  reactor.burner = {
    type = "burner",
    -- In Hard Mode this burner is only an inserter-accessible fuel buffer.
    -- Its fluid boxes have no pipe connections, so native fusion conversion
    -- cannot run; the hidden recipe core consumes the cells instead.
    fuel_categories = {"stellar-fusion-" .. suffix},
    effectivity = 1,
    fuel_inventory_size = 1,
    emissions_per_minute = {pollution = 0},
    light_flicker = {color = {0.1, 0.7, 1.0}, minimum_intensity = 0, maximum_intensity = 0.12}
  }

  reactor.minimum_input_temperature = balance.plasma.cold_temperature
  reactor.target_temperature = tier.temperature
  reactor.maximum_input_temperature = balance.plasma.cold_temperature
  reactor.water_reflection = nil

  return reactor
end

local function make_hidden_reactor_core(index, suffix, level)
  local cold = "stellar-plasma-cold-" .. suffix
  local hot = "stellar-plasma-hot-" .. suffix
  local connections = balance.mode == "hard"
    and reactor_pipe_connections()
    or {input = {}, output = {}}
  local core = table.deepcopy(assembler_source)

  core.name = "stellar-plasma-reactor-core-" .. suffix
  core.icon = reactor_icons[index]
  core.icon_size = 128
  core.flags = {
    "placeable-off-grid",
    "not-on-map",
    "not-blueprintable",
    "not-deconstructable",
    "not-repairable",
    "not-flammable",
    "not-upgradable",
    "not-in-kill-statistics",
    "not-in-made-in",
    "no-automated-item-insertion",
    "no-automated-item-removal"
  }
  core.selectable_in_game = false
  core.minable = nil
  core.placeable_by = nil
  core.collision_box = {{-9.9, -9.9}, {9.9, 9.9}}
  core.selection_box = {{-10, -10}, {10, 10}}
  core.collision_mask = {layers = {}}
  core.tile_width = 20
  core.tile_height = 20
  core.max_health = 1000000
  core.fast_replaceable_group = nil
  core.next_upgrade = nil

  -- No visible machine graphics: the player's reactor shell supplies all
  -- graphics, while this internal machine only runs the fixed recipe.
  core.graphics_set = nil
  core.graphics_set_flipped = nil
  core.working_sound = nil
  core.dying_explosion = nil
  core.corpse = nil
  core.water_reflection = nil
  core.draw_copper_wires = false
  core.draw_circuit_wires = false
  core.circuit_wire_max_distance = 0
  core.circuit_connector = nil
  core.circuit_connector_flipped = nil

  core.energy_source = {type = "electric", usage_priority = "primary-input"}
  core.energy_usage = level.power_input
  core.crafting_speed = 1
  core.crafting_categories = {"stellar-plasma-reactor"}
  core.fixed_recipe = "stellar-plasma-reactor-cycle-" .. suffix
  core.disabled_when_recipe_not_researched = false
  core.ingredient_count = 1
  core.module_slots = 0
  core.allowed_effects = {}
  core.quality_affects_energy_usage = false
  core.crafting_speed_quality_multiplier = {
    normal = 1,
    uncommon = 1,
    rare = 1,
    epic = 1,
    legendary = 1
  }
  core.show_recipe_icon = false
  core.show_recipe_icon_on_map = false
  core.fluid_boxes_off_when_no_fluid_recipe = false
  core.fluid_boxes = {
    fluid_box(
      cold,
      "input",
      connections.input,
      balance.plasma.reactor_buffer_volume
    ),
    fluid_box(
      hot,
      "output",
      connections.output,
      balance.plasma.reactor_buffer_volume
    )
  }

  return core
end

local visible_reactors = {}
local hidden_cores = {}

for index, suffix in ipairs(balance.level_order) do
  local level = balance.reactors[suffix]
  local tier = balance.tiers[suffix]

  visible_reactors[#visible_reactors + 1] =
    make_visible_reactor(index, suffix, level, tier)

  -- These internal cores exist in both modes so saves can safely switch
  -- modes without changing or deleting the visible reactor prototype type.
  hidden_cores[#hidden_cores + 1] =
    make_hidden_reactor_core(index, suffix, level)
end

data:extend(visible_reactors)
data:extend(hidden_cores)
