-- Starlight Collector: static body and a separate beam layer.
-- The beam is intentionally a separate Sprite so it can be replaced by an
-- Animation later without changing the collector body.
local base = "__stellar-energy__/graphics/Stellar Energy/"
data:extend({
  {
    type = "simple-entity-with-owner",
    name = "stellar-starlight-collector",
    icon = "__space-age__/graphics/icons/space-platform-hub.png",
    icon_size = 64,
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
      layers = {
        {
          filename = base .. "Starlight Collector.png",
          width = 1024,
          height = 768,
          scale = 1.0
        },
        {
          filename = base .. "Collector beam.png",
          width = 160,
          height = 384,
          scale = 1.0,
          -- Additional adjustment from the previous position: +4 px X, +8 px Y.
          shift = {0.4375, -16.6375},
          draw_as_glow = true
        }
      }
    },
    render_layer = "object"
  }
})
