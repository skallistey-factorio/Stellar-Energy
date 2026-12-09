-- Concentrated starlight interworld transmitter and receiver.
-- Each device uses its dedicated 1024x1024 artwork at native scale.
local source = data.raw["storage-tank"]["storage-tank"]
assert(source, "Stellar Energy requires the vanilla storage-tank prototype")

local function make_device(name, item_name, production_type, graphics_file, width, height)
  local entity = table.deepcopy(source)
  entity.name = name
  entity.icon = "__space-age__/graphics/icons/space-platform-hub.png"
  entity.icon_size = 64
  entity.flags = {"placeable-player", "player-creation"}
  entity.minable = {mining_time = 1, result = item_name}
  entity.max_health = 5000
  entity.corpse = "big-remnants"

  -- Artwork dimensions define the footprint at 32 pixels per tile.
  local half_width = width / 64
  local half_height = height / 64
  entity.collision_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.selection_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.tile_width = width / 32
  entity.tile_height = height / 32
  entity.tile_buildability_rules = {
    {
      area = {{-half_width, -half_height}, {half_width, half_height}},
      required_tiles = {layers = {ground_tile = true}}
    }
  }

  entity.fluid_box = table.deepcopy(source.fluid_box)
  entity.fluid_box.volume = 10000
  entity.fluid_box.filter = "stellar-concentrated-starlight"
  entity.fluid_box.production_type = production_type
  entity.fluid_box.pipe_connections = {
    {direction = defines.direction.north, position = {0.5, -half_height + 0.5}},
    {direction = defines.direction.east, position = {half_width - 0.5, 0.5}},
    {direction = defines.direction.south, position = {0.5, half_height - 0.5}},
    {direction = defines.direction.west, position = {-half_width + 0.5, 0.5}}
  }

  entity.window_bounding_box = {{-1, -1}, {1, 1}}
  entity.flow_length_in_ticks = 360
  entity.two_direction_only = false
  entity.show_fluid_icon = true

  local picture = {
    filename = "__stellar-energy__/graphics/Stellar Energy/" .. graphics_file,
    width = width,
    height = height,
    scale = 1.0,
    frame_count = 1,
    line_length = 1,
    priority = "high"
  }
  entity.pictures = table.deepcopy(source.pictures)
  entity.pictures.picture = {
    north = table.deepcopy(picture),
    east = table.deepcopy(picture),
    south = table.deepcopy(picture),
    west = table.deepcopy(picture)
  }
  return entity
end

local function make_planet_device(name, item_name, production_type, graphics_file, width, height)
  local entity = table.deepcopy(source)
  entity.name = name
  entity.icon = "__space-age__/graphics/icons/space-platform-hub.png"
  entity.icon_size = 64
  entity.flags = {"placeable-player", "player-creation"}
  entity.minable = {mining_time = 1, result = item_name}
  entity.max_health = 5000
  entity.corpse = "big-remnants"

  -- Artwork dimensions define the footprint at 32 pixels per tile.
  local half_width = width / 64
  local half_height = height / 64
  entity.collision_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.selection_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.tile_width = width / 32
  entity.tile_height = height / 32
  entity.tile_buildability_rules = {
    {
      area = {{-half_width, -half_height}, {half_width, half_height}},
      required_tiles = {layers = {ground_tile = true}}
    }
  }

  entity.fluid_box = table.deepcopy(source.fluid_box)
  entity.fluid_box.volume = 10000
  entity.fluid_box.filter = "stellar-concentrated-starlight"
  entity.fluid_box.production_type = production_type
  entity.fluid_box.pipe_connections = {
    {direction = defines.direction.north, position = {0.5, -half_height + 0.5}},
    {direction = defines.direction.east, position = {half_width - 0.5, 0.5}},
    {direction = defines.direction.south, position = {0.5, half_height - 0.5}},
    {direction = defines.direction.west, position = {-half_width + 0.5, 0.5}}
  }

  entity.window_bounding_box = {{-1, -1}, {1, 1}}
  entity.flow_length_in_ticks = 360
  entity.two_direction_only = false
  entity.show_fluid_icon = true

  local picture = {
    filename = "__stellar-energy__/graphics/Stellar Energy/" .. graphics_file,
    width = width,
    height = height,
    scale = 1.0,
    frame_count = 1,
    line_length = 1,
    priority = "high"
  }
  entity.pictures = table.deepcopy(source.pictures)
  entity.pictures.picture = {
    north = table.deepcopy(picture),
    east = table.deepcopy(picture),
    south = table.deepcopy(picture),
    west = table.deepcopy(picture)
  }
  return entity
end

