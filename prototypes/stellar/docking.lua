-- Temporary docking-node prototypes.
-- The steel-chest artwork is a vanilla placeholder and will be replaced
-- with Stellar Energy's own clamp graphics once the docking layout is final.
local function make_docking_node(name)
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
    }
  }
end

data:extend({
  make_docking_node("stellar-station-docking-clamp"),
  make_docking_node("stellar-ship-docking-clamp")
})
