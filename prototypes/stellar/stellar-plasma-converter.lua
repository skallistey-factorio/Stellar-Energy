-- Stellar Plasma Converter.
-- A dedicated fluid-capable production machine. It accepts Concentrated
-- Starlight through its north pipe and outputs Stellar Plasma to the south.
local source = data.raw["assembling-machine"]["assembling-machine-3"]
local chemical_plant = data.raw["assembling-machine"]["chemical-plant"]
assert(source, "Stellar Energy requires assembling-machine-3")
assert(chemical_plant and chemical_plant.fluid_boxes, "Stellar Energy requires chemical-plant fluid box definitions")

local input_source
local output_source
for _, box in ipairs(chemical_plant.fluid_boxes) do
  if box.production_type == "input" and not input_source then input_source = box end
  if box.production_type == "output" and not output_source then output_source = box end
end
assert(input_source and output_source, "Stellar Energy could not find chemical plant input/output fluid boxes")

local converter = table.deepcopy(source)
converter.name = "stellar-plasma-converter"
converter.icon = "__base__/graphics/icons/chemical-plant.png"
converter.icon_size = 64
converter.flags = {"placeable-player", "player-creation"}
converter.minable = {mining_time = 1, result = "stellar-plasma-converter"}
converter.max_health = 1500
converter.corpse = "big-remnants"
converter.crafting_categories = {"stellar-energy-conversion"}
converter.crafting_speed = 1
converter.energy_usage = "10MW"

-- This prototype is an assembling-machine, so its main sprite belongs in
-- graphics_set.animation (a single Animation is used for every direction).
-- The repository PNG is currently 1024x1024. Scale it to the inherited
-- 3x3-machine footprint so the existing north/south pipe locations remain
-- on the perimeter of the building.
converter.graphics_set = {
  animation = {
    filename = "__stellar-energy__/graphics/Stellar Energy/Stellar Plasma Converter.png",
    priority = "high",
    width = 1024,
    height = 1024,
    frame_count = 1,
    line_length = 1,
    scale = 0.09375,
    shift = {0, 0}
  }
}
-- Do not allow the copied vanilla flipped graphics or the old unsupported
-- `pictures` field to compete with the dedicated sprite above.
converter.graphics_set_flipped = nil
converter.pictures = nil

-- Keep the standard 3x3 placement footprint. The fluid connections below
-- are already placed at y = +/-1, matching this footprint.
converter.collision_box = {{-1.2, -1.2}, {1.2, 1.2}}
converter.selection_box = {{-1.5, -1.5}, {1.5, 1.5}}
converter.tile_width = 3
converter.tile_height = 3

local input_box = table.deepcopy(input_source)
input_box.production_type = "input"
input_box.filter = "stellar-concentrated-starlight"
input_box.volume = 1000
input_box.pipe_connections = {
  {flow_direction = "input", direction = defines.direction.north, position = {0, -1}}
}

local output_box = table.deepcopy(output_source)
output_box.production_type = "output"
output_box.filter = "stellar-plasma"
output_box.volume = 1000
output_box.pipe_connections = {
  {flow_direction = "output", direction = defines.direction.south, position = {0, 1}}
}

converter.fluid_boxes = {input_box, output_box}
converter.fluid_boxes_off_when_no_fluid_recipe = true

data:extend({converter})
