-- Hidden repair inventories and invisible inserter-facing proxies.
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
local prototypes_to_add = {}
for _, name in ipairs(targets) do
  local hidden_name = "stellar-maintenance-store-" .. name
  prototypes_to_add[#prototypes_to_add + 1] = {
    type = "container", name = hidden_name,
    flags = {"not-on-map", "not-blueprintable", "not-deconstructable"},
    inventory_size = 6, quality = "normal",
    collision_box = {{0, 0}, {0, 0}}, selection_box = {{0, 0}, {0, 0}},
    selectable_in_game = false, max_health = 1,
    picture = {filename = "__core__/graphics/empty.png", width = 1, height = 1}
  }
  prototypes_to_add[#prototypes_to_add + 1] = {
    type = "proxy-container", name = "stellar-maintenance-input-" .. name,
    flags = {"placeable-neutral", "not-deconstructable"},
    icon = "__base__/graphics/icons/repair-pack.png", icon_size = 64,
    -- The invisible proxy covers the largest supported footprint so inserters
    -- can target the building perimeter while the original entity remains intact.
    collision_box = {{-16, -13.5}, {16, 13.5}},
    collision_mask = {layers = {}},
    selection_box = {{0, 0}, {0, 0}},
    selectable_in_game = false, max_health = 1,
    picture = {filename = "__core__/graphics/empty.png", width = 1, height = 1}
  }
end
data:extend(prototypes_to_add)
