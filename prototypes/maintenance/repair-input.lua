-- Hidden repair inventories and invisible inserter-facing proxies.
-- The proxy uses the exact collision footprint of its target building so an
-- inserter can drop items onto any valid tile occupied by that building.

local targets = {
  "stellar-starlight-collector",
  "stellar-starlight-processor",
  "stellar-concentrated-starlight-receiver",
  "stellar-concentrated-starlight-transmitter",
  "stellar-orbit-starlight-transmitter",
  "stellar-planet-starlight-receiver",
  "stellar-plasma-converter",
  "stellar-plasma-generator",
  "stellar-ship-docking-clamp",
  "stellar-station-docking-clamp"
}

local function find_entity_prototype(name)
  local entity_types = {
    "simple-entity-with-owner",
    "storage-tank",
    "assembling-machine",
    "generator"
  }

  for _, entity_type in ipairs(entity_types) do
    local prototypes_of_type = data.raw[entity_type]
    local prototype = prototypes_of_type and prototypes_of_type[name]
    if prototype then return prototype end
  end

  return nil
end

local prototypes_to_add = {}

for _, name in ipairs(targets) do
  local source = find_entity_prototype(name)
  if not source then
    error("Stellar Energy: maintenance target prototype not found: " .. name)
  end

  local hidden_name = "stellar-maintenance-store-" .. name
  prototypes_to_add[#prototypes_to_add + 1] = {
    type = "container",
    name = hidden_name,
    flags = {"not-on-map", "not-blueprintable", "not-deconstructable"},
    inventory_size = 6,
    inventory_type = "with_filters_and_bar",
    quality = "normal",
    collision_box = {{0, 0}, {0, 0}},
    selection_box = {{0, 0}, {0, 0}},
    selectable_in_game = false,
    max_health = 1,
    picture = {
      filename = "__core__/graphics/empty.png",
      width = 1,
      height = 1
    }
  }

  prototypes_to_add[#prototypes_to_add + 1] = {
    type = "proxy-container",
    name = "stellar-maintenance-input-" .. name,
    flags = {
      "placeable-neutral",
      "not-deconstructable",
      "no-automated-item-removal",
      "hide-alt-info"
    },
    icon = "__base__/graphics/icons/repair-pack.png",
    icon_size = 64,
    -- The proxy collides with ground tiles only. This makes it selectable
    -- as an inserter drop target without colliding with buildings or players.
    collision_box = table.deepcopy(
      source.collision_box or {{-0.45, -0.45}, {0.45, 0.45}}
    ),
    collision_mask = {
      layers = {ground_tile = true},
      colliding_with_tiles_only = true
    },
    selection_box = {{0, 0}, {0, 0}},
    selectable_in_game = false,
    draw_inventory_content = false,
    max_health = 1,
    picture = {
      filename = "__core__/graphics/empty.png",
      width = 1,
      height = 1
    }
  }
end

data:extend(prototypes_to_add)
