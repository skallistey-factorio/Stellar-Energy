-- Starlight Collector: static body plus a runtime-controlled beam.
-- The beam is a separate sprite prototype so the runtime script can show it
-- only while a compatible adjacent processor has free fluid capacity.
local base = "__stellar-energy__/graphics/Stellar Energy/"

data:extend({
  {
    type = "simple-entity-with-owner",
    name = "stellar-starlight-collector",
    icon = "__stellar-energy__/graphics/icons/Starlight-Collector-icon.png",
    icon_size = 256,
    flags = {"placeable-player", "player-creation"},
    minable = {mining_time = 1, result = "stellar-starlight-collector"},
    max_health = 5000,
    corpse = "big-remnants",
    collision_box = {{-16, -12}, {16, 12}},
    selection_box = {{-16, -12}, {16, 12}},
    tile_width = 32,
    tile_height = 24,
    tile_buildability_rules = {
      {
        area = {{-16, -12}, {16, 12}},
        required_tiles = {layers = {ground_tile = true}}
      }
    },
    picture = {
      filename = base .. "Starlight Collector.png",
      width = 1024,
      height = 768,
      scale = 1.0
    },
    render_layer = "object"
  },
  {
    type = "sprite",
    name = "stellar-starlight-collector-beam",
    filename = base .. "Collector beam.png",
    width = 160,
    height = 384,
    scale = 1.0,
    -- Preserve the beam's previously tuned position.
    shift = {0.4375, -16.6375},
    draw_as_glow = true
  }
})
