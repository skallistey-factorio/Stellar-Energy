-- Dedicated Stellar Station upper floor.
-- The vanilla Space Age foundation remains the structural layer underneath.
-- Stellar Station Foundation is a mineable cover tile, like concrete on land.
local base_item = data.raw.item["space-platform-foundation"]
local base_tile = data.raw.tile["space-platform-foundation"]

if not base_item then
  error("Stellar Energy: Space Age item 'space-platform-foundation' was not found.")
end
if not base_tile then
  error("Stellar Energy: Space Age tile 'space-platform-foundation' was not found.")
end

-- Space Age explicitly prevents its platform foundation from being covered.
-- Enable the cover layer; the Stellar Energy item below only targets this tile.
base_tile.allows_being_covered = true

local item = table.deepcopy(base_item)
item.name = "stellar-station-foundation"
item.localised_name = {"item-name.stellar-station-foundation"}
item.order = "z[stellar-station-foundation]"
item.weight = 0
item.space_platform_request_priority = nil
item.place_as_tile = {
  result = "stellar-station-foundation",
  condition_size = 1,
  condition = {layers = {}},
  tile_condition = {"space-platform-foundation"}
}

local tile = table.deepcopy(base_tile)
tile.name = "stellar-station-foundation"
tile.localised_name = {"tile-name.stellar-station-foundation"}

-- Dedicated artwork supplied for Stellar Station Foundation.
-- Keep the original PNG files unchanged; their frames are already prepared.
local graphics = "__stellar-energy__/graphics/stellar-station-foundation/"
tile.variants = {
  main = {
    {
      picture = graphics .. "tile1.png",
      count = 12,
      line_length = 12,
      size = 1,
      scale = 0.5
    }
  },
  transition = {
    draw_background_layer_under_tiles = true,
    overlay_layout = {
      inner_corner = {
        spritesheet = graphics .. "tile-inner-corner.png",
        count = 4,
        line_length = 1,
        tile_height = 2,
        scale = 0.5
      },
      outer_corner = {
        spritesheet = graphics .. "tile-outer-corner.png",
        count = 4,
        line_length = 1,
        tile_height = 2,
        scale = 0.5
      },
      side = {
        spritesheet = graphics .. "tile-side.png",
        count = 32,
        line_length = 16,
        tile_height = 2,
        scale = 0.5
      },
      u_transition = {
        spritesheet = graphics .. "tile-u.png",
        count = 4,
        line_length = 1,
        tile_height = 2,
        scale = 0.5
      },
      o_transition = {
        spritesheet = graphics .. "tile-o.png",
        count = 1,
        scale = 0.5
      }
    }
  }
}

-- This is a removable cover layer, not a structural foundation.
tile.is_foundation = false
tile.weight = 0
tile.allows_being_covered = true
tile.layer = base_tile.layer + 1
tile.placeable_by = {item = "stellar-station-foundation", count = 1}
tile.map_color = {r = 0.78, g = 0.81, b = 0.84, a = 1}

if tile.minable then
  tile.minable.result = "stellar-station-foundation"
  tile.minable.results = nil
end

data:extend({item, tile})
