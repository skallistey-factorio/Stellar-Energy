-- Stellar Energy docking nodes and the Station Core.
-- Docking nodes remain simple-entity-with-owner so existing saves do not
-- need an entity-type migration. Their custom GUI is opened by a world-click input.

local function make_node(name, icon, graphics_file, width, height, sprite_width, sprite_height)
  -- 32 pixels equal one Factorio tile. Use the complete PNG dimensions for
  -- the physical footprint as well as the visible drawing footprint.
  local half_width = width / 64
  local half_height = height / 64
  local collision_box = {
    {-half_width, -half_height},
    {half_width, half_height}
  }

  -- The station connector faces East. Keep its physical collision edge
  -- 0.01 tile inside the visual 24-tile outline so the adjacent 25th
  -- foundation column remains buildable. The selection/drawing boxes stay
  -- at their exact PNG dimensions.
  if name == "stellar-station-docking-clamp" then
    -- Keep all four physical edges slightly inside the 24x24 outline.
    -- The 0.01-tile clearance prevents Factorio's tile placement checks
    -- from treating a touching boundary as occupying the neighbouring row
    -- or column. The visible selection/drawing boxes remain exactly 24x24.
    collision_box[1][1] = -half_width + 0.01
    collision_box[2][1] = half_width - 0.01
    collision_box[1][2] = -half_height + 0.01
    collision_box[2][2] = half_height - 0.01
  elseif name == "stellar-ship-docking-clamp" then
    -- Apply the same clearance to every edge of the 20x20 ship adapter.
    -- Its visual selection/drawing boxes remain exactly 20x20.
    collision_box[1][1] = -half_width + 0.01
    collision_box[2][1] = half_width - 0.01
    collision_box[1][2] = -half_height + 0.01
    collision_box[2][2] = half_height - 0.01
  end

  return {
    type = "simple-entity-with-owner",
    name = name,
    icon = icon,
    icon_size = 256,
    flags = {"placeable-player", "player-creation"},
    max_health = 500,
    minable = {mining_time = 0.5, result = name},
    -- Full physical footprints: 768px = 24x24 tiles; 640px = 20x20 tiles.
    collision_box = collision_box,
    selection_box = {
      {-half_width, -half_height},
      {half_width, half_height}
    },
    -- Make the grid alignment explicit. Even dimensions are centered on
    -- tile transitions, preventing an extra tile column at the east edge.
    tile_width = width / 32,
    tile_height = height / 32,
    drawing_box = {
      {-half_width, -half_height},
      {half_width, half_height}
    },
    picture = {
      filename = "__stellar-energy__/graphics/Stellar Energy/" .. graphics_file,
      priority = "extra-high",
      -- The new clean artwork is cropped to its visible canvas. Keep the
      -- established 24x24 / 20x20 collision and tile footprints unchanged.
      width = sprite_width or width,
      height = sprite_height or height,
      scale = 1.0,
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

local function make_ship_hub_proxy(vanilla_hub)
  -- A proxy-container cannot be a second Space Platform Hub, but it can reuse
  -- the vanilla hub artwork. Flatten the hub's layered picture into the
  -- proxy's Sprite so the docked ship keeps the familiar hub appearance.
  local picture_layers = {}
  for _, render_layer in ipairs(
    vanilla_hub.graphics_set and vanilla_hub.graphics_set.picture or {}
  ) do
    for _, sprite in ipairs(render_layer.layers or {}) do
      local copied_sprite = table.deepcopy(sprite)
      -- LayeredSprite supports render_layer, so retain the vanilla hub's
      -- depth ordering instead of flattening every piece onto one plane.
      copied_sprite.render_layer = render_layer.render_layer
      picture_layers[#picture_layers + 1] = copied_sprite
    end
  end

  if #picture_layers == 0 then
    error("Stellar Energy: vanilla space platform hub graphics were not found.")
  end

  return {
    type = "proxy-container",
    name = "stellar-ship-hub-proxy",
    icon = vanilla_hub.icon,
    icon_size = vanilla_hub.icon_size,
    flags = {"placeable-neutral", "not-deconstructable"},
    max_health = vanilla_hub.max_health,
    collision_box = table.deepcopy(vanilla_hub.collision_box),
    selection_box = table.deepcopy(vanilla_hub.selection_box),
    picture = {layers = picture_layers},
    draw_inventory_content = true,
    selectable_in_game = true,
    surface_conditions = table.deepcopy(vanilla_hub.surface_conditions)
  }
end

local function make_core_placement()
  return {
    type = "simple-entity-with-owner",
    name = "stellar-station-core",
    localised_name = {"entity-name.stellar-station-core"},
    icon = "__stellar-energy__/graphics/icons/Stellar-Station-Core-icon.png",
    icon_size = 1024,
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
  make_node(
    "stellar-station-docking-clamp",
    "__stellar-energy__/graphics/icons/Stellar-Station-Docking-Node-icon.png",
    "Stellar Station Docking Node.png",
    768, 768, 672, 512
  ),
  make_node(
    "stellar-ship-docking-clamp",
    "__stellar-energy__/graphics/icons/Stellar-Platform-Docking-Adapter-icon.png",
    "Stellar Platform Docking Adapter.png",
    640, 640, 544, 448
  ),
  make_reservation_blocker(),
  make_core_placement(),
  station_core,
  make_ship_hub_proxy(vanilla_hub),
  {
    type = "custom-input",
    name = "stellar-energy-open-docking-node",
    key_sequence = "mouse-button-1",
    action = "lua",
    consuming = "none"
  }
})
