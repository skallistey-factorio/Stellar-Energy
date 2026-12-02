-- Stellar Energy docking and cargo-port prototypes.
-- Steel-chest graphics are temporary placeholders until original art is ready.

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

local function make_cargo_port(name, minable)
  local entity = table.deepcopy(data.raw.container["steel-chest"])
  entity.name = name
  entity.icon = "__base__/graphics/icons/steel-chest.png"
  entity.icon_size = 64
  entity.inventory_size = 48
  entity.minable = minable and {mining_time = 0.5, result = name} or nil
  entity.next_upgrade = nil
  entity.fast_replaceable_group = nil
  return entity
end

data:extend({
  make_docking_node("stellar-station-docking-clamp"),
  make_docking_node("stellar-ship-docking-clamp"),
  make_cargo_port("stellar-station-cargo-port", false),
  make_cargo_port("stellar-ship-cargo-port", true)
})
