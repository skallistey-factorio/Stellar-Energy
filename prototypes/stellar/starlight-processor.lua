-- Starlight Processor. Internal transfer is handled by the runtime script;
-- this machine exposes the resulting fluid through a pipe connection.
local source = data.raw["assembling-machine"]["assembling-machine-1"]
assert(source, "Stellar Energy requires assembling-machine-1")

local processor = table.deepcopy(source)
processor.name = "stellar-starlight-processor"
-- The processor has a custom 25x25 footprint, so it cannot upgrade to the vanilla assembler.
processor.next_upgrade = nil
processor.icon = "__space-age__/graphics/icons/space-platform-hub.png"
processor.icon_size = 64
processor.flags = {"placeable-player", "player-creation"}
processor.minable = {mining_time = 1, result = "stellar-starlight-processor"}
processor.max_health = 5000
processor.corpse = "big-remnants"
processor.collision_box = {{-12.5, -12.5}, {12.5, 12.5}}
processor.selection_box = {{-12.5, -12.5}, {12.5, 12.5}}
processor.tile_width = 25
processor.tile_height = 25
processor.tile_buildability_rules = {
  {
    area = {{-12.5, -12.5}, {12.5, 12.5}},
    required_tiles = {layers = {ground_tile = true}}
  }
}
processor.crafting_categories = {"crafting"}
processor.fluid_boxes_off_when_no_fluid_recipe = false
processor.crafting_speed = 1
processor.energy_source = {type = "void"}
processor.energy_usage = "1W"
processor.module_slots = 0
processor.allowed_effects = {}
processor.fluid_boxes = {
  {
    production_type = "output",
    volume = 10000,
    filter = "stellar-concentrated-starlight",
    pipe_connections = {
      {flow_direction = "output", direction = defines.direction.north, position = {0, -12}},
      {flow_direction = "output", direction = defines.direction.east, position = {12, 0}},
      {flow_direction = "output", direction = defines.direction.south, position = {0, 12}},
      {flow_direction = "output", direction = defines.direction.west, position = {-12, 0}}
    }
  }
}
processor.graphics_set = {
  animation = {
    layers = {
      {
        filename = "__stellar-energy__/graphics/Stellar Energy/Starlight Processor.png",
        width = 800,
        height = 800,
        frame_count = 1,
        line_length = 1,
        scale = 1,
        priority = "high"
      }
    }
  }
}
processor.open_sound = nil
processor.close_sound = nil
data:extend({processor})
