-- Concentrated starlight interworld transmitter and receiver.
-- Each device uses its dedicated 1024x1024 artwork at native scale.
local source = data.raw["storage-tank"]["storage-tank"]
assert(source, "Stellar Energy requires the vanilla storage-tank prototype")

local entity_icons = {
  ["stellar-concentrated-starlight-transmitter"] = "__stellar-energy__/graphics/icons/Stellar-Concentrated-Starlight-Transmitter-icon.png",
  ["stellar-concentrated-starlight-receiver"] = "__stellar-energy__/graphics/icons/Stellar-Concentrated-Starlight-Receiver-icon.png",
  ["stellar-orbit-starlight-transmitter"] = "__stellar-energy__/graphics/icons/Stellar-Orbit-Starlight-Transmitter-icon.png",
  ["stellar-planet-starlight-receiver"] = "__stellar-energy__/graphics/icons/Stellar-Planet-Starlight-Receiver-icon.png"
}

local function make_device(name, item_name, production_type, graphics_file, width, height)
  local entity = table.deepcopy(source)
  entity.name = name
  entity.icon = entity_icons[name]
  entity.icon_size = 128
  entity.flags = {"placeable-player", "player-creation"}
  entity.minable = {mining_time = 1, result = item_name}
  entity.max_health = 5000
  entity.corpse = "big-remnants"

  -- Artwork dimensions define the footprint at 32 pixels per tile.
  local half_width = width / 64
  local half_height = height / 64
  entity.collision_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.selection_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.tile_width = width / 32
  entity.tile_height = height / 32
  entity.tile_buildability_rules = {
    {
      area = {{-half_width, -half_height}, {half_width, half_height}},
      required_tiles = {layers = {ground_tile = true}}
    }
  }

  entity.fluid_box = table.deepcopy(source.fluid_box)
  entity.fluid_box.volume = 10000
  entity.fluid_box.filter = "stellar-concentrated-starlight"
  entity.fluid_box.production_type = production_type
  -- Pipe ports are defined by the requested tile numbers, counting from
  -- the left edge or bottom edge of the artwork.
  if name == "stellar-concentrated-starlight-transmitter" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.south, position = {-4, 9.5}}
    }
  elseif name == "stellar-concentrated-starlight-receiver" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.west, position = {-10.5, 8}},
      {direction = defines.direction.east, position = {10.5, 8}},
      {direction = defines.direction.south, position = {-4.5, 13}},
      {direction = defines.direction.south, position = {5.5, 13}}
    }
  elseif name == "stellar-orbit-starlight-transmitter" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.south, position = {-6.5, 13}},
      {direction = defines.direction.south, position = {6.5, 13}}
    }
  elseif name == "stellar-planet-starlight-receiver" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.south, position = {-7, 9}},
      {direction = defines.direction.south, position = {8, 9}}
    }
  else
    error("Stellar Energy: no pipe connection layout defined for " .. name)
  end

  entity.window_bounding_box = {{-1, -1}, {1, 1}}
  entity.flow_length_in_ticks = 360
  entity.two_direction_only = false
  entity.show_fluid_icon = true

  local picture = {
    filename = "__stellar-energy__/graphics/Stellar Energy/" .. graphics_file,
    width = width,
    height = height,
    scale = 1.0,
    frame_count = 1,
    line_length = 1,
    priority = "high"
  }
  entity.pictures = table.deepcopy(source.pictures)
  entity.pictures.picture = {
    north = table.deepcopy(picture),
    east = table.deepcopy(picture),
    south = table.deepcopy(picture),
    west = table.deepcopy(picture)
  }
  return entity
end
data:extend({
  make_device("stellar-concentrated-starlight-transmitter",
    "stellar-concentrated-starlight-transmitter", "input", "Stellar Concentrated Starlight Transmitter.png", 800, 640),
  make_device("stellar-concentrated-starlight-receiver",
    "stellar-concentrated-starlight-receiver", "output", "Stellar Concentrated Starlight Receiver.png", 704, 864)
})

-- Both devices become craftable with Space Platform technology.
local technology = data.raw.technology["space-platform"]
if technology then
  technology.effects = technology.effects or {}
  local unlocks = {
    "stellar-concentrated-starlight-transmitter",
    "stellar-concentrated-starlight-receiver"
  }
  for _, recipe_name in ipairs(unlocks) do
    local already_unlocked = false
    for _, effect in pairs(technology.effects) do
      if effect.type == "unlock-recipe" and effect.recipe == recipe_name then
        already_unlocked = true
        break
      end
    end
    if not already_unlocked then
      technology.effects[#technology.effects + 1] = {
        type = "unlock-recipe",
        recipe = recipe_name
      }
    end
  end
end


-- Planet-local orbital-to-surface pair. Separate prototypes keep this
-- automatic one-planet link independent from the Stellar Station network.
local function make_planet_device(name, item_name, production_type, graphics_file, width, height)
  local entity = table.deepcopy(source)
  entity.name = name
  entity.icon = "__space-age__/graphics/icons/space-platform-hub.png"
  entity.icon_size = 64
  entity.flags = {"placeable-player", "player-creation"}
  entity.minable = {mining_time = 1, result = item_name}
  entity.max_health = 5000
  entity.corpse = "big-remnants"

  -- Artwork dimensions define the footprint at 32 pixels per tile.
  local half_width = width / 64
  local half_height = height / 64
  entity.collision_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.selection_box = {{-half_width, -half_height}, {half_width, half_height}}
  entity.tile_width = width / 32
  entity.tile_height = height / 32
  entity.tile_buildability_rules = {
    {
      area = {{-half_width, -half_height}, {half_width, half_height}},
      required_tiles = {layers = {ground_tile = true}}
    }
  }

  entity.fluid_box = table.deepcopy(source.fluid_box)
  entity.fluid_box.volume = 10000
  entity.fluid_box.filter = "stellar-concentrated-starlight"
  entity.fluid_box.production_type = production_type
  -- Planetary device ports use the requested tile numbers, counted from
  -- the left edge of the sprite.
  if name == "stellar-orbit-starlight-transmitter" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.south, position = {-6.5, 13}},
      {direction = defines.direction.south, position = {6.5, 13}}
    }
  elseif name == "stellar-planet-starlight-receiver" then
    entity.fluid_box.pipe_connections = {
      {direction = defines.direction.south, position = {-7, 9}},
      {direction = defines.direction.south, position = {8, 9}}
    }
  else
    error("Stellar Energy: no planetary pipe connection layout defined for " .. name)
  end

  entity.window_bounding_box = {{-1, -1}, {1, 1}}
  entity.flow_length_in_ticks = 360
  entity.two_direction_only = false
  entity.show_fluid_icon = true

  local picture = {
    filename = "__stellar-energy__/graphics/Stellar Energy/" .. graphics_file,
    width = width,
    height = height,
    scale = 1.0,
    frame_count = 1,
    line_length = 1,
    priority = "high"
  }
  entity.pictures = table.deepcopy(source.pictures)
  entity.pictures.picture = {
    north = table.deepcopy(picture),
    east = table.deepcopy(picture),
    south = table.deepcopy(picture),
    west = table.deepcopy(picture)
  }
  return entity
end
data:extend({
  make_planet_device("stellar-orbit-starlight-transmitter", "stellar-orbit-starlight-transmitter", "input", "Stellar Orbit Starlight Transmitter.png", 768, 864),
  make_planet_device("stellar-planet-starlight-receiver", "stellar-planet-starlight-receiver", "output", "Stellar Planet Starlight Receiver.png", 800, 608)
})

if technology then
  for _, recipe_name in ipairs({"stellar-orbit-starlight-transmitter", "stellar-planet-starlight-receiver"}) do
    local found = false
    for _, effect in pairs(technology.effects or {}) do
      if effect.type == "unlock-recipe" and effect.recipe == recipe_name then found = true break end
    end
    if not found then
      technology.effects[#technology.effects + 1] = {type = "unlock-recipe", recipe = recipe_name}
    end
  end
end
