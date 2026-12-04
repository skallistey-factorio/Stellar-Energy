-- Dedicated Stellar Station foundation.
-- Clone the Space Age foundation so its appearance and placement behavior
-- remain identical, while using a separate tile/item identity.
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

local tile = table.deepcopy(base_tile)
tile.name = "stellar-station-foundation"
tile.localised_name = {"tile-name.stellar-station-foundation"}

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
