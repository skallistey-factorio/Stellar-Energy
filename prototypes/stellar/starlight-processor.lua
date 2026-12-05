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

-- The artwork is 800x800 at scale 1: exactly 25x25 tiles.
-- Keep the visual/selection footprint at 25x25, but make the collision
-- footprint slightly smaller so the processor can be built directly beside
-- the 32x24 collector without a placement gap or collision overlap.
processor.collision_box = {{-11.5, -11.5}, {11.5, 11.5}}
processor.selection_box = {{-12.5, -12.5}, {12.5, 12.5}}
processor.tile_width = 25
processor.tile_height = 25
processor.tile_buildability_rules = {
  {
    area = {{-11.5, -11.5}, {11.5, 11.5}},
    required_tiles = {layers = {ground_tile = true}}
  }
}

-- Pipe ports sit on the outer edge of the 25x25 artwork.
-- Storage tanks do not support per-connection flow_direction; the fluidbox
-- is configured as output-only.
processor.fluid_box = table.deepcopy(source.fluid_box)
processor.fluid_box.volume = 10000
processor.fluid_box.filter = "stellar-concentrated-starlight"
processor.fluid_box.production_type = "output"
processor.fluid_box.pipe_connections = {
  {direction = defines.direction.north, position = {0, -12.5}},
  {direction = defines.direction.east, position = {12.5, 0}},
  {direction = defines.direction.south, position = {0, 12.5}},
  {direction = defines.direction.west, position = {-12.5, 0}}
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
