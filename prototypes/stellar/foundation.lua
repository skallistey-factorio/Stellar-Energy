-- Dedicated Stellar Station upper floor.
-- The vanilla Space Age foundation remains underneath as the structural tile;
-- this separate item provides the expensive, mineable station surface layer.
local base_item = data.raw.item["space-platform-foundation"]
local base_tile = data.raw.tile["space-platform-foundation"]

if not base_item then
  error("Stellar Energy: Space Age item 'space-platform-foundation' was not found.")
end
if not base_tile then
  error("Stellar Energy: Space Age tile 'space-platform-foundation' was not found.")
end

local item = table.deepcopy(base_item)
item.name = "stellar-station-foundation"
item.localised_name = {"item-name.stellar-station-foundation"}
item.order = "z[stellar-station-foundation]"
if not item.place_as_tile then
  error("Stellar Energy: vanilla space platform foundation item has no place_as_tile definition.")
end
item.place_as_tile.result = "stellar-station-foundation"
-- The cloned vanilla item is restricted to empty-space (with invert=true),
-- which makes it impossible to place this overlay on an existing platform.
-- Use an unrestricted collision-mask condition and explicitly whitelist the
-- vanilla structural foundation as the only valid underlying tile.
item.place_as_tile.condition = {layers = {}}
item.place_as_tile.invert = false
item.place_as_tile.condition_size = 1
item.place_as_tile.tile_condition = {"space-platform-foundation"}

local tile = table.deepcopy(base_tile)
tile.name = "stellar-station-foundation"
tile.localised_name = {"tile-name.stellar-station-foundation"}

-- The vanilla foundation remains underneath as the structural platform tile.
-- This prototype is the removable, zero-mass upper construction layer.
tile.is_foundation = false
tile.weight = 0
tile.allows_being_covered = true
tile.tint = {r = 0.94, g = 0.96, b = 1.0, a = 1}
tile.map_color = {r = 0.78, g = 0.81, b = 0.84, a = 1}

if tile.minable then
  if tile.minable.result == "space-platform-foundation" then
    tile.minable.result = "stellar-station-foundation"
  end
  for _, result in ipairs(tile.minable.results or {}) do
    if result.name == "space-platform-foundation" then
      result.name = "stellar-station-foundation"
    end
  end
end

data:extend({item, tile})
