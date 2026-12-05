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
-- 10 kg per tile: a full stack of 100 weighs 1,000 kg and fits in one rocket.
item.weight = 10 * kg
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

-- Match Space Exploration's own space-platform-plating sprite layout.
-- The PNGs are kept unchanged: the corner and U sheets are single tall=false
-- sprites, while the side sheet contains 16 sprites. Do not add line_length
-- or tile_height here; those settings change the source rectangle calculation.
local graphics = "__stellar-energy__/graphics/stellar-station-foundation/"
tile.variants = {
  main = {
    {
      picture = graphics .. "tile1.png",
      count = 12,
      size = 1,
      scale = 0.5
    }
  },
  transition = {
    overlay_layout = {
      inner_corner = {
        spritesheet = graphics .. "tile-inner-corner.png",
        count = 1,
        tall = false,
        scale = 0.5
      },
      outer_corner = {
        spritesheet = graphics .. "tile-outer-corner.png",
        count = 1,
        tall = false,
        scale = 0.5
      },
      side = {
        spritesheet = graphics .. "tile-side.png",
        count = 16,
        tall = false,
        scale = 0.5
      },
      u_transition = {
        spritesheet = graphics .. "tile-u.png",
        count = 1,
        tall = false,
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
-- The upper cover uses the ordinary ground-tile collision layer.
-- The hidden Space Age foundation underneath remains responsible for the
-- platform/space collision rules. Do not copy its space collision mask here:
-- that mask causes entity ghosts to be removed when this cover is placed.
tile.collision_mask = {layers = {ground_tile = true}}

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
