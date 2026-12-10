-- Starlight Processor.
-- This is a storage tank, not a crafting machine: it has no recipe GUI.
-- The runtime script fills its filtered fluid box when an adjacent
-- Starlight Collector is found.
local source = data.raw["storage-tank"]["storage-tank"]
assert(source, "Stellar Energy requires the vanilla storage-tank prototype")

local processor = table.deepcopy(source)
processor.name = "stellar-starlight-processor"
processor.icon = "__stellar-energy__/graphics/icons/Starlight-Processor-icon.png"
processor.icon_size = 128
processor.flags = {"placeable-player", "player-creation"}
processor.minable = {mining_time = 1, result = "stellar-starlight-processor"}
processor.max_health = 5000
processor.corpse = "big-remnants"

-- Artwork: 800x800 px at scale 0.96 = 768x768 px = 24x24 tiles.
-- Keep the visual/build grid at 24x24, but leave a 0.1-tile clearance
-- inside each collision edge so this entity can be placed directly beside
-- another building without the collision boxes touching.
processor.collision_box = {{-11.9, -11.9}, {11.9, 11.9}}
processor.selection_box = {{-12, -12}, {12, 12}}
processor.tile_width = 24
processor.tile_height = 24
processor.tile_buildability_rules = {
  {
    area = {{-12, -12}, {12, 12}},
    required_tiles = {layers = {ground_tile = true}}
  }
}

-- Storage tanks do not support per-connection flow_direction.
-- The fluidbox itself is output-only. With an even 24x24 entity grid, the
-- entity origin is on tile intersections; half-integer offsets put pipe
-- connection markers at tile centers rather than at tile intersections.
-- Each port is placed in the outermost tile, 0.5 tile inside the artwork edge.
processor.fluid_box = table.deepcopy(source.fluid_box)
processor.fluid_box.volume = 10000
processor.fluid_box.filter = "stellar-concentrated-starlight"
processor.fluid_box.production_type = "output"
processor.fluid_box.pipe_connections = {
  {direction = defines.direction.north, position = {0.5, -11.5}},
  {direction = defines.direction.east, position = {11.5, 0.5}},
  {direction = defines.direction.south, position = {0.5, 11.5}},
  {direction = defines.direction.west, position = {-11.5, 0.5}}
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
  scale = 0.96,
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
