-- Starlight Processor.
-- This is a storage tank, not a crafting machine: it has no recipe GUI.
-- The runtime script fills its filtered fluid box when an adjacent
-- Starlight Collector is found.
local source = data.raw["storage-tank"]["storage-tank"]
assert(source, "Stellar Energy requires the vanilla storage-tank prototype")

local processor = table.deepcopy(source)
processor.name = "stellar-starlight-processor"
processor.icon = "__space-age__/graphics/icons/space-platform-hub.png"
processor.icon_size = 64
processor.flags = {"placeable-player", "player-creation"}
processor.minable = {mining_time = 1, result = "stellar-starlight-processor"}
processor.max_health = 5000
processor.corpse = "big-remnants"

-- The previous 24x24 footprint left a one-tile placement gap.
-- Reduce the actual footprint to 22x22 so it can be placed directly
-- against the collector on the tile grid.
processor.collision_box = {{-11, -11}, {11, 11}}
processor.selection_box = {{-12, -12}, {12, 12}}
processor.tile_width = 22
processor.tile_height = 22
processor.tile_buildability_rules = {
  {
    area = {{-11, -11}, {11, 11}},
    required_tiles = {layers = {ground_tile = true}}
  }
}

-- Storage tanks are pipeline entities and do not support per-connection
-- flow_direction. The fluidbox itself is output-only; all four ports are
-- ordinary pipe outlets and the tank cannot be used as a fluid input.
processor.fluid_box = table.deepcopy(source.fluid_box)
processor.fluid_box.volume = 10000
processor.fluid_box.filter = "stellar-concentrated-starlight"
processor.fluid_box.production_type = "output"
processor.fluid_box.pipe_connections = {
  {direction = defines.direction.north, position = {0, -11}},
  {direction = defines.direction.east, position = {11, 0}},
  {direction = defines.direction.south, position = {0, 11}},
  {direction = defines.direction.west, position = {-11, 0}}
}

processor.window_bounding_box = {{-1, -1}, {1, 1}}
processor.flow_length_in_ticks = 360
processor.two_direction_only = false
processor.show_fluid_icon = true

-- StorageTankPrototype uses Sprite4Way for its main picture.
local picture = {
  filename = "__stellar-energy__/graphics/Stellar Energy/Starlight Processor.png",
  width = 800,
  height = 800,
  frame_count = 1,
  line_length = 1,
  scale = 1,
  priority = "high"
}
processor.pictures = table.deepcopy(source.pictures)
processor.pictures.picture = {
  north = table.deepcopy(picture),
  east = table.deepcopy(picture),
  south = table.deepcopy(picture),
  west = table.deepcopy(picture)
}

data:extend({processor})
