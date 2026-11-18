local source = data.raw.generator and data.raw.generator["steam-turbine"]
assert(source, "Stellar Energy requires the base steam-turbine prototype")

local levels = {
  { level = 1, usage = 2, output = "11.64MW", health = 1500 },
  { level = 2, usage = 4, output = "23.28MW", health = 2200 },
  { level = 3, usage = 8, output = "46.56MW", health = 3200 },
  { level = 4, usage = 16, output = "93.12MW", health = 4500 }
}

local function enlarge_sprites(value, factor)
  if type(value) ~= "table" then return end
  if value.filename or value.filenames then
    value.scale = (value.scale or 1) * factor
    if value.shift then
      value.shift = {value.shift[1] * factor, value.shift[2] * factor}
    end
  end
  for key, child in pairs(value) do
    if key ~= "shift" then enlarge_sprites(child, factor) end
  end
end

local turbines = {}
for _, level in ipairs(levels) do
  local suffix = "mk" .. level.level
  local turbine = table.deepcopy(source)
  turbine.name = "stellar-plasma-turbine-" .. suffix
  turbine.icon = "__base__/graphics/icons/steam-turbine.png"
  turbine.minable = {mining_time = 0.6, result = turbine.name}
  turbine.max_health = level.health
  turbine.collision_box = {{-2.9, -2.9}, {2.9, 2.9}}
  turbine.selection_box = {{-3, -3}, {3, 3}}
  turbine.tile_width = 6
  turbine.tile_height = 6
  turbine.fast_replaceable_group = "stellar-plasma-turbine"
  turbine.fluid_usage_per_tick = level.usage
  turbine.max_power_output = level.output
  turbine.maximum_temperature = 500
  turbine.minimum_input_temperature = 500
  turbine.maximum_input_temperature = 500
  turbine.scale_fluid_usage = true
  turbine.burns_fluid = false
  turbine.fluid_box.volume = 2000
  turbine.fluid_box.filter = "steam"
  turbine.fluid_box.pipe_connections = {
    {flow_direction = "input", direction = defines.direction.south, position = {0, 2.75}},
    {flow_direction = "input", direction = defines.direction.north, position = {0, -2.75}},
    {flow_direction = "input", direction = defines.direction.east, position = {2.75, 0}},
    {flow_direction = "input", direction = defines.direction.west, position = {-2.75, 0}}
  }
  turbine.two_direction_only = false
  enlarge_sprites(turbine.pictures, 1.4)
  turbines[#turbines + 1] = turbine
end

data:extend(turbines)
