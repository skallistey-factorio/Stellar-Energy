-- Stellar Energy docking nodes and the Station Core.
-- Docking nodes remain simple-entity-with-owner so existing saves do not
-- need an entity-type migration. Their custom GUI is opened by a world-click input.

local function make_node(name)
  return {
    type = "simple-entity-with-owner",
    name = name,
    icon = "__base__/graphics/icons/steel-chest.png",
    icon_size = 64,
    flags = {"placeable-player", "player-creation"},
    max_health = 500,
    minable = {mining_time = 0.5, result = name},
    collision_box = {{-0.45, -0.45}, {0.45, 0.45}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    picture = {
      filename = "__base__/graphics/entity/steel-chest/steel-chest.png",
      priority = "extra-high",
      width = 64,
      height = 64,
      shift = {0, 0}
    },
    surface_conditions = {
      {property = "pressure", min = 0, max = 0}
    }
  }
end

local function make_reservation_blocker()
  return {
    type = "simple-entity-with-owner",
    name = "stellar-docking-reservation-blocker",
    flags = {"not-on-map", "not-blueprintable", "not-deconstructable"},
    selectable_in_game = false,
    max_health = 1,
    collision_box = {{-0.48, -0.48}, {0.48, 0.48}},
    selection_box = {{0, 0}, {0, 0}},
    collision_mask = {layers = {object = true}},
    picture = {
      filename = "__core__/graphics/empty.png",
      priority = "very-low",
      width = 1,
      height = 1
    },
    surface_conditions = {
      {property = "pressure", min = 0, max = 0}
    }
  }
end

local function make_core_placement()
  return {
    type = "simple-entity-with-owner",
    name = "stellar-station-core",
    localised_name = {"entity-name.stellar-station-core"},
    icon = "__space-age__/graphics/icons/space-platform-hub.png",
    icon_size = 64,
    flags = {"placeable-player", "player-creation"},
    max_health = 500,
    minable = {mining_time = 0.5, result = "stellar-station-core"},
    collision_box = {{-0.45, -0.45}, {0.45, 0.45}},
    selection_box = {{-0.5, -0.5}, {0.5, 0.5}},
    picture = {
      filename = "__base__/graphics/entity/steel-chest/steel-chest.png",
      priority = "extra-high",
      width = 64,
      height = 64,
      shift = {0, 0}
    },
    surface_conditions = {
      {property = "pressure", min = 0, max = 0}
    }
  }
end

local vanilla_hub = data.raw["space-platform-hub"]
  and data.raw["space-platform-hub"]["space-platform-hub"]

if not vanilla_hub then
  error("Stellar Energy: Space Age prototype 'space-platform-hub' was not found.")
end

local station_core = table.deepcopy(vanilla_hub)
station_core.name = "stellar-station-core-hub"
station_core.localised_name = {"entity-name.stellar-station-core-hub"}
station_core.order = "z[stellar-station-core-hub]"
station_core.minable = nil

data:extend({
  make_node("stellar-station-docking-clamp"),
  make_node("stellar-ship-docking-clamp"),
  make_reservation_blocker(),
  make_core_placement(),
  station_core,
  {
    type = "custom-input",
    name = "stellar-energy-open-docking-node",
    key_sequence = "mouse-button-1",
    action = "lua",
    consuming = "none"
  }
})
