-- ============================================================
-- STELLAR ENERGY - DOCKING NODES AND RESERVED BERTHS
-- Factorio 2.1 + Space Age
-- ============================================================
-- This module owns stable docking-node IDs, node GUIs, connector
-- orientation checks and station-side berth reservations.
-- Actual platform-area transfer is deliberately kept separate: the
-- reserved geometry must be verified before any platform is hidden.
-- ============================================================

local M = {}
local dock_ship
local undock_ship
local active_clone_capture = nil

local STATION_NAME = "Stellar Station"
local STATION_CORE = "stellar-station-core-hub"
local STATION_CLAMP = "stellar-station-docking-clamp"
local SHIP_HUB_PROXY = "stellar-ship-hub-proxy"
local SHIP_CLAMP = "stellar-ship-docking-clamp"
local BLOCKER = "stellar-docking-reservation-blocker"
local FRAME_NAME = "stellar-energy-docking-node-gui"
local PROBES_ANIMATION_NAME = "stellar-station-docking-probes-animation"
local PROBES_TIMING = require("config.docking-animation-timing")

local DIR = {
  [defines.direction.north] = {x = 0, y = -1, name = "north"},
  [defines.direction.east] = {x = 1, y = 0, name = "east"},
  [defines.direction.south] = {x = 0, y = 1, name = "south"},
  [defines.direction.west] = {x = -1, y = 0, name = "west"}
}

local function default_direction(kind)
  return kind == "ship" and defines.direction.west or defines.direction.east
end

local OPPOSITE = {
  [defines.direction.north] = defines.direction.south,
  [defines.direction.east] = defines.direction.west,
  [defines.direction.south] = defines.direction.north,
  [defines.direction.west] = defines.direction.east
}

local function valid(object)
  return object and object.valid
end

local function get_state()
  storage.stellar_energy_docking = storage.stellar_energy_docking or {}
  local state = storage.stellar_energy_docking

  -- The old experimental implementation stored docks directly under force
  -- indices. Keep those legacy entries untouched while migrating to named
  -- tables so existing saves can be recovered safely.
  state.next_node_id = state.next_node_id or 1
  state.nodes_by_unit = state.nodes_by_unit or {}
  state.nodes_by_id = state.nodes_by_id or {}
  state.reservations = state.reservations or {}
  state.gui = state.gui or {}
  state.probes_animations_active = state.probes_animations_active or {}
  return state
end

local function node_kind(entity)
  if not valid(entity) then return nil end
  if entity.name == SHIP_CLAMP then return "ship" end
  if entity.name == STATION_CLAMP then return "station" end
  return nil
end

local function get_platform(entity)
  local surface = valid(entity) and entity.surface
  if not valid(surface) then return nil end
  local platform = surface.platform
  return valid(platform) and platform or nil
end

local function ensure_node(entity)
  local kind = node_kind(entity)
  if not kind or not entity.unit_number then return nil end

  local state = get_state()
  local entry = state.nodes_by_unit[entity.unit_number]
  if entry and entry.entity == entity then
    entry.platform = get_platform(entity)
    entry.kind = kind
    -- Direction is determined by the fixed artwork, never by saved GUI state.
    entry.direction = default_direction(kind)
    return entry
  end

  local id = string.format("SE-%06d", state.next_node_id)
  state.next_node_id = state.next_node_id + 1

  entry = {
    id = id,
    kind = kind,
    entity = entity,
    platform = get_platform(entity),
    target_id = nil,
    direction = default_direction(kind),
    direction_render_id = nil
  }

  state.nodes_by_unit[entity.unit_number] = entry
  state.nodes_by_id[id] = entry
  return entry
end

local function resolve_node(id)
  if type(id) ~= "string" or id == "" then return nil end
  local entry = get_state().nodes_by_id[id]
  if not entry or not valid(entry.entity) then return nil end
  entry.platform = get_platform(entry.entity)
  return entry
end

local function tile_key(x, y)
  return tostring(x) .. "," .. tostring(y)
end

local function get_foundation_bounds(surface)
  if not valid(surface) then return nil end

  -- A covered station foundation is visible as the Stellar Energy floor tile.
  -- Count both names so docking geometry remains identical before and after
  -- the upper layer is installed.
  local tiles = surface.find_tiles_filtered{name = "space-platform-foundation"}
  local overlays = surface.find_tiles_filtered{name = "stellar-station-foundation"}
  for _, tile in pairs(overlays or {}) do
    tiles[#tiles + 1] = tile
  end
  if not tiles or #tiles == 0 then return nil end

  local left, top = math.huge, math.huge
  local right, bottom = -math.huge, -math.huge
  local positions = {}
  local lookup = {}

  for _, tile in pairs(tiles) do
    local p = tile.position
    local key = tile_key(p.x, p.y)
    if not lookup[key] then
      left = math.min(left, p.x)
      top = math.min(top, p.y)
      right = math.max(right, p.x + 1)
      bottom = math.max(bottom, p.y + 1)
      positions[#positions + 1] = {x = p.x, y = p.y}
      lookup[key] = true
    end
  end

  return {
    left = left,
    top = top,
    right = right,
    bottom = bottom,
    width = right - left,
    height = bottom - top
  }, positions, lookup
end

local GEOMETRY_EPSILON = 0.001
local STATION_CONNECTOR_EDGE_INSET = 0.01
local DOCKING_GRID_ALIGNMENT_EPSILON = 0.02

local function entity_half_extents(entity)
  if not valid(entity) then return nil end
  local box = entity.bounding_box
  return (box.right_bottom.x - box.left_top.x) / 2,
    (box.right_bottom.y - box.left_top.y) / 2
end

local function footprint_has_foundation(position, half_width, half_height, tile_lookup)
  if not tile_lookup then return false end

  local left = math.floor(position.x - half_width + GEOMETRY_EPSILON)
  local top = math.floor(position.y - half_height + GEOMETRY_EPSILON)
  local right = math.ceil(position.x + half_width - GEOMETRY_EPSILON) - 1
  local bottom = math.ceil(position.y + half_height - GEOMETRY_EPSILON) - 1

  for x = left, right do
    for y = top, bottom do
      if not tile_lookup[tile_key(x, y)] then return false end
    end
  end
  return true
end

local function node_is_on_facing_edge(entity, bounds, selected_direction, tile_lookup)
  if not valid(entity) or not bounds or not DIR[selected_direction] then return false end

  -- The yellow selection outline defines where the player places the node
  -- against the platform edge. The collision box is deliberately inset by
  -- 0.01 tile, so it must not be used for the edge-alignment comparison.
  -- Keep using the physical collision box below to verify foundation coverage.
  local collision_box = entity.bounding_box
  if collision_box.left_top.x < bounds.left - GEOMETRY_EPSILON
    or collision_box.left_top.y < bounds.top - GEOMETRY_EPSILON
    or collision_box.right_bottom.x > bounds.right + GEOMETRY_EPSILON
    or collision_box.right_bottom.y > bounds.bottom + GEOMETRY_EPSILON
    or not footprint_has_foundation(
      entity.position,
      (collision_box.right_bottom.x - collision_box.left_top.x) / 2,
      (collision_box.right_bottom.y - collision_box.left_top.y) / 2,
      tile_lookup
    ) then
    return false
  end

  -- selection_box is the exact 21x16 / 17x14 artwork placement outline.
  -- Compare that outline with the platform's tile boundary; the 0.01
  -- collision inset is intentionally ignored for this specific check.
  local selection_box = entity.selection_box
  if selected_direction == defines.direction.west then
    return math.abs(selection_box.left_top.x - bounds.left) <= DOCKING_GRID_ALIGNMENT_EPSILON
  elseif selected_direction == defines.direction.east then
    return math.abs(selection_box.right_bottom.x - bounds.right) <= DOCKING_GRID_ALIGNMENT_EPSILON
  elseif selected_direction == defines.direction.north then
    return math.abs(selection_box.left_top.y - bounds.top) <= DOCKING_GRID_ALIGNMENT_EPSILON
  elseif selected_direction == defines.direction.south then
    return math.abs(selection_box.right_bottom.y - bounds.bottom) <= DOCKING_GRID_ALIGNMENT_EPSILON
  end

  return false
end

local function migrate_legacy_node_position(entity, entry, bounds, tile_lookup)
  if entry.placement_migration_version == 5 or entry.docked_copy_of
    or entry.docked_platform_index then
    return
  end

  local platform = get_platform(entity)
  if valid(platform) then
    local docks = get_state().docks or {}
    if docks[platform.index] then return end
    for _, dock in pairs(docks) do
      if dock.station_platform_index == platform.index then return end
    end
  end

  if node_is_on_facing_edge(entity, bounds, entry.direction, tile_lookup) then
    entry.placement_migration_version = 5
    return
  end

  -- Re-align existing nodes to the exact edge of their full collision box.
  -- Do not rely on the former 1x1 anchor position: explicit tile_width /
  -- tile_height now control the building grid for new placements.
  local box = entity.bounding_box
  local target_x
  if entry.direction == defines.direction.east then
    local expected_right = bounds.right
    if entity.name == STATION_CLAMP then
      expected_right = expected_right - STATION_CONNECTOR_EDGE_INSET
    end
    target_x = expected_right - (box.right_bottom.x - entity.position.x)
  elseif entry.direction == defines.direction.west then
    local expected_left = bounds.left
    if entity.name == SHIP_CLAMP then
      expected_left = expected_left + 0.01
    end
    target_x = expected_left - (box.left_top.x - entity.position.x)
  else
    entry.placement_migration_version = 4
    return
  end

  local half_width, half_height = entity_half_extents(entity)
  if not half_width or not half_height then return end

  local min_y = math.ceil(bounds.top + half_height - GEOMETRY_EPSILON)
  local max_y = math.floor(bounds.bottom - half_height + GEOMETRY_EPSILON)
  if min_y > max_y then
    entry.placement_migration_version = 4
    return
  end

  local preferred_y = math.floor(entity.position.y + 0.5)
  preferred_y = math.max(min_y, math.min(max_y, preferred_y))

  -- Prefer the previous cross-axis position, then search nearby rows if that
  -- part of the platform does not have enough foundation or is obstructed.
  for distance = 0, max_y - min_y do
    local candidates = distance == 0
      and {preferred_y}
      or {preferred_y - distance, preferred_y + distance}

    for _, y in ipairs(candidates) do
      if y >= min_y and y <= max_y
        and footprint_has_foundation(
          {x = target_x, y = y}, half_width, half_height, tile_lookup
        ) then
        if entity.teleport({x = target_x, y = y}, nil, false, false) then
          entry.placement_migration_version = 4
          return
        end
      end
    end
  end

  -- A blocked node is left untouched and checked again on the next scan.
  -- Do not mark the migration complete until the full footprint is aligned.
end

local function make_area(bounds, dx, dy)
  return {
    left_top = {x = bounds.left + dx, y = bounds.top + dy},
    right_bottom = {x = bounds.right + dx, y = bounds.bottom + dy}
  }
end

local function areas_overlap(a, b)
  return a.left_top.x < b.right_bottom.x
    and a.right_bottom.x > b.left_top.x
    and a.left_top.y < b.right_bottom.y
    and a.right_bottom.y > b.left_top.y
end

local function destroy_render(id)
  if not id then return end
  local object = rendering.get_object_by_id(id)
  if valid(object) then object.destroy() end
end

local function set_probe_frame(entry, frame)
  entry.probes_frame = math.max(1, math.min(PROBES_TIMING.frame_count, frame))
  local object = entry.probes_render_id
    and rendering.get_object_by_id(entry.probes_render_id)
    or nil
  if valid(object) then
    -- animation_offset is compatible with Factorio 2.1 and can position a
    -- paused render animation without relying on the newer animation_frame API.
    object.animation_speed = 0
    object.animation_offset = entry.probes_frame - 1
  end
end

local function ensure_probe_visual(entry)
  if not entry or entry.kind ~= "station" or not valid(entry.entity) then return end

  if entry.probes_animation_state == nil then
    if entry.docked_platform_index then
      entry.probes_animation_state = "docked"
      entry.probes_frame = PROBES_TIMING.frame_count
    else
      entry.probes_animation_state = "idle"
      entry.probes_frame = 1
    end
  end
  entry.probes_frame = entry.probes_frame or 1

  local object = entry.probes_render_id
    and rendering.get_object_by_id(entry.probes_render_id)
    or nil

  if not valid(object) then
    -- Pure visual overlay: it is not an entity and has no collision or
    -- selection box. It follows the station node and is drawn above buildings.
    object = rendering.draw_animation{
      animation = PROBES_ANIMATION_NAME,
      target = {
        entity = entry.entity,
        offset = {x = 9.8125, y = 0.03125}
      },
      surface = entry.entity.surface,
      animation_speed = 0,
      animation_offset = entry.probes_frame - 1,
      x_scale = 1,
      y_scale = 1,
      render_layer = "higher-object-above"
    }
    entry.probes_render_id = object and object.id or nil
  else
    object.animation_speed = 0
    object.animation_offset = entry.probes_frame - 1
  end

  if entry.probes_animation_state == "docking"
    or entry.probes_animation_state == "undocking" then
    get_state().probes_animations_active[entry.entity.unit_number] = entry
  end
end

local function advance_probe_animations()
  local active = get_state().probes_animations_active
  if not next(active) then return end

  for unit_number, entry in pairs(active) do
    if not entry or not valid(entry.entity) then
      active[unit_number] = nil
    else
      local mode = entry.probes_animation_state
      local frame = entry.probes_frame or 1
      local next_frame
      local duration_frame

      if mode == "docking" then
        if frame >= PROBES_TIMING.frame_count then
          entry.probes_animation_state = "docked"
          active[unit_number] = nil
        else
          next_frame = frame + 1
          duration_frame = frame
        end
      elseif mode == "undocking" then
        if frame <= 1 then
          entry.probes_animation_state = "idle"
          active[unit_number] = nil
        else
          next_frame = frame - 1
          -- Reverse playback uses the same duration as the matching forward step.
          duration_frame = frame - 1
        end
      else
        active[unit_number] = nil
      end

      if next_frame then
        local last_tick = entry.probes_last_tick or game.tick
        local duration = PROBES_TIMING.frame_duration_ticks[duration_frame] or 1
        if game.tick - last_tick >= duration then
          entry.probes_last_tick = last_tick + duration
          set_probe_frame(entry, next_frame)
          if (mode == "docking" and next_frame >= PROBES_TIMING.frame_count)
            or (mode == "undocking" and next_frame <= 1) then
            entry.probes_animation_state = mode == "docking" and "docked" or "idle"
            active[unit_number] = nil
          end
        end
      end
    end
  end
end

local function start_probe_animation(entry, direction)
  if not entry or entry.kind ~= "station" or not valid(entry.entity) then return end

  ensure_probe_visual(entry)
  if direction == "docking" then
    entry.probes_animation_state = "docking"
    entry.probes_frame = 1
  elseif direction == "undocking" then
    entry.probes_animation_state = "undocking"
    entry.probes_frame = PROBES_TIMING.frame_count
  else
    return
  end

  entry.probes_last_tick = game.tick
  set_probe_frame(entry, entry.probes_frame)
  get_state().probes_animations_active[entry.entity.unit_number] = entry
end

local function remove_reservation_blockers(surface, reservation)
  if not valid(surface) or not reservation then return end

  local positions = reservation.blocker_positions or {}
  for _, position in ipairs(positions) do
    local blockers = surface.find_entities_filtered{
      name = BLOCKER,
      position = {x = position.x + 0.5, y = position.y + 0.5}
    }
    for _, blocker in pairs(blockers) do
      if valid(blocker) then blocker.destroy() end
    end
  end
end

local function clear_reservation(station_unit)
  local state = get_state()
  local reservation = state.reservations[station_unit]
  if not reservation then return end

  local surface = game.surfaces[reservation.surface_index]
  remove_reservation_blockers(surface, reservation)

  for _, id in ipairs(reservation.tile_render_ids or {}) do
    destroy_render(id)
  end
  destroy_render(reservation.rectangle_render_id)
  destroy_render(reservation.connector_render_id)
  destroy_render(reservation.label_render_id)
  state.reservations[station_unit] = nil
end

local function tile_sets_overlap(a_lookup, b_lookup)
  if not a_lookup or not b_lookup then return false end
  for key in pairs(a_lookup) do
    if b_lookup[key] then return true end
  end
  return false
end

local function area_has_foreign_reservation(state, station_unit, surface_index, tile_lookup, area)
  for other_unit, reservation in pairs(state.reservations) do
    if other_unit ~= station_unit and reservation.surface_index == surface_index then
      if reservation.tile_lookup and tile_lookup then
        if tile_sets_overlap(tile_lookup, reservation.tile_lookup) then return true end
      elseif reservation.area and areas_overlap(area, reservation.area) then
        -- Compatibility with reservations created by the previous rectangular implementation.
        return true
      end
    end
  end
  return false
end

local function draw_reservation(surface, area, station_node, station_direction, ship_id, width, height, tile_positions)
  local tile_render_ids = {}
  for _, tile in ipairs(tile_positions or {}) do
    local rectangle = rendering.draw_rectangle{
      surface = surface,
      left_top = {x = tile.x, y = tile.y},
      right_bottom = {x = tile.x + 1, y = tile.y + 1},
      color = {r = 1, g = 0.12, b = 0.12, a = 0.24},
      width = 1,
      filled = true,
      draw_on_ground = true
    }
    tile_render_ids[#tile_render_ids + 1] = rectangle.id
  end

  local connector = rendering.draw_line{
    surface = surface,
    from = station_node.position,
    to = {
      x = station_node.position.x + DIR[station_direction].x * 1.5,
      y = station_node.position.y + DIR[station_direction].y * 1.5
    },
    color = {r = 0.25, g = 0.85, b = 1, a = 0.95},
    width = 4
  }

  local label = rendering.draw_text{
    surface = surface,
    target = {
      x = (area.left_top.x + area.right_bottom.x) / 2,
      y = area.left_top.y + 0.5
    },
    text = ship_id .. "  " .. width .. "x" .. height,
    color = {r = 1, g = 0.35, b = 0.35},
    scale = 1.5,
    alignment = "center",
    vertical_alignment = "top",
    draw_on_ground = false
  }

  return tile_render_ids, connector.id, label.id
end

local function create_blockers(surface, force, tile_positions)
  local positions = {}
  for _, tile in ipairs(tile_positions or {}) do
    local blocker = surface.create_entity{
      name = BLOCKER,
      position = {x = tile.x + 0.5, y = tile.y + 0.5},
      force = force,
      create_build_effect_smoke = false
    }
    if not valid(blocker) then
      for _, position in ipairs(positions) do
        local created = surface.find_entities_filtered{
          name = BLOCKER,
          position = {x = position.x + 0.5, y = position.y + 0.5}
        }
        for _, entity in pairs(created) do
          if valid(entity) then entity.destroy() end
        end
      end
      return nil
    end
    positions[#positions + 1] = {x = tile.x, y = tile.y}
  end
  return positions
end

local function create_reservation(station_node, ship_entry)
  local state = get_state()
  local station_entry = ensure_node(station_node)
  local ship_node = ship_entry and ship_entry.entity
  local ship_platform = ship_entry and ship_entry.platform
  local station_platform = get_platform(station_node)

  if not valid(station_platform) or not valid(ship_platform) then
    return false, {"stellar-energy.docking-gui-no-platform"}
  end
  if station_platform.name ~= STATION_NAME
    or not valid(station_platform.hub)
    or station_platform.hub.name ~= STATION_CORE then
    return false, {"stellar-energy.docking-gui-station-platform-only"}
  end
  if ship_platform.name == STATION_NAME then
    return false, {"stellar-energy.docking-gui-ship-platform-only"}
  end
  if station_platform.index == ship_platform.index then
    return false, {"stellar-energy.docking-gui-same-platform"}
  end
  if station_node.force.index ~= ship_node.force.index then
    return false, {"stellar-energy.docking-gui-wrong-force"}
  end

  local station_bounds, _, station_tile_lookup =
    get_foundation_bounds(station_platform.surface)
  local ship_bounds, ship_tile_positions, ship_tile_lookup =
    get_foundation_bounds(ship_platform.surface)
  if not station_bounds or not ship_bounds or not ship_tile_positions then
    return false, {"stellar-energy.docking-gui-no-foundation"}
  end

  if not node_is_on_facing_edge(
      station_node, station_bounds, station_entry.direction, station_tile_lookup
    )
    or not node_is_on_facing_edge(
      ship_node, ship_bounds, ship_entry.direction, ship_tile_lookup
    ) then
    return false, {"stellar-energy.docking-gui-not-edge"}
  end

  if OPPOSITE[station_entry.direction] ~= ship_entry.direction then
    return false, {"stellar-energy.docking-gui-direction-mismatch"}
  end

  local direction = DIR[station_entry.direction]
  -- Use the visible placement outlines for grid-to-grid spacing. The
  -- physical collision boxes are intentionally inset by 0.01 tile on each
  -- side, so using them here would produce a fractional 18.98-tile offset
  -- instead of the exact 19-tile centre distance (10.5 + 8.5).
  local station_box = station_node.selection_box
  local ship_box = ship_node.selection_box

  local station_extent
  local ship_extent
  if direction.x > 0 then
    station_extent = station_box.right_bottom.x - station_node.position.x
    ship_extent = ship_node.position.x - ship_box.left_top.x
  elseif direction.x < 0 then
    station_extent = station_node.position.x - station_box.left_top.x
    ship_extent = ship_box.right_bottom.x - ship_node.position.x
  elseif direction.y > 0 then
    station_extent = station_box.right_bottom.y - station_node.position.y
    ship_extent = ship_node.position.y - ship_box.left_top.y
  else
    station_extent = station_node.position.y - station_box.left_top.y
    ship_extent = ship_box.right_bottom.y - ship_node.position.y
  end

  -- The visible 21x16 and 17x14 outlines meet exactly on the tile grid; the small physical
  -- collision inset remains a clearance gap and is not part of this offset.
  local connector_distance = station_extent + ship_extent
  local destination_ship_node = {
    x = station_node.position.x + direction.x * connector_distance,
    y = station_node.position.y + direction.y * connector_distance
  }

  local dx = destination_ship_node.x - ship_node.position.x
  local dy = destination_ship_node.y - ship_node.position.y
  local aligned_dx = math.floor(dx + 0.5)
  local aligned_dy = math.floor(dy + 0.5)
  if math.abs(dx - aligned_dx) > DOCKING_GRID_ALIGNMENT_EPSILON
    or math.abs(dy - aligned_dy) > DOCKING_GRID_ALIGNMENT_EPSILON then
    return false, {"stellar-energy.docking-gui-alignment-error"}
  end
  dx = aligned_dx
  dy = aligned_dy

  local area = make_area(ship_bounds, dx, dy)
  local surface = station_platform.surface
  if area.left_top.x < -100000 or area.left_top.y < -100000
    or area.right_bottom.x > 100000 or area.right_bottom.y > 100000 then
    return false, {"stellar-energy.docking-gui-area-out-of-bounds"}
  end

  local berth_tiles = {}
  local berth_tile_lookup = {}
  for _, tile in ipairs(ship_tile_positions) do
    local target_tile = {x = tile.x + dx, y = tile.y + dy}
    berth_tiles[#berth_tiles + 1] = target_tile
    berth_tile_lookup[tile_key(target_tile.x, target_tile.y)] = true
  end

  if area_has_foreign_reservation(
    state, station_node.unit_number, surface.index, berth_tile_lookup, area
  ) then
    return false, {"stellar-energy.docking-gui-area-reserved"}
  end

  -- Check only the exact foundation tiles of the selected platform. The
  -- empty corners around an L-shaped or stepped platform remain usable.
  for _, tile in ipairs(berth_tiles) do
    if surface.get_tile(tile.x, tile.y).name ~= "empty-space" then
      return false, {"stellar-energy.docking-gui-area-blocked"}
    end

    local entities = surface.find_entities_filtered{
      area = {
        {x = tile.x, y = tile.y},
        {x = tile.x + 1, y = tile.y + 1}
      }
    }
    for _, entity in pairs(entities or {}) do
      if entity.name ~= BLOCKER then
        return false, {"stellar-energy.docking-gui-area-blocked"}
      end
    end
  end

  clear_reservation(station_node.unit_number)

  local blocker_positions = create_blockers(surface, station_node.force, berth_tiles)
  if not blocker_positions then
    return false, {"stellar-energy.docking-gui-blocker-failed"}
  end

  local tile_render_ids, connector_id, label_id = draw_reservation(
    surface, area, station_node, station_entry.direction, ship_entry.id,
    ship_bounds.width, ship_bounds.height, berth_tiles
  )

  local reservation = {
    station_unit_number = station_node.unit_number,
    ship_node_id = ship_entry.id,
    ship_platform_index = ship_platform.index,
    ship_node_unit_number = ship_node.unit_number,
    station_platform_index = station_platform.index,
    surface_index = surface.index,
    area = area,
    offset = {x = dx, y = dy},
    width = ship_bounds.width,
    height = ship_bounds.height,
    ship_tile_positions = ship_tile_positions,
    tile_positions = berth_tiles,
    tile_lookup = berth_tile_lookup,
    blocker_positions = blocker_positions,
    tile_render_ids = tile_render_ids,
    connector_render_id = connector_id,
    label_render_id = label_id,
    created_tick = game.tick
  }

  state.reservations[station_node.unit_number] = reservation
  station_entry.target_id = ship_entry.id
  station_entry.reservation = reservation
  return true, {
    "stellar-energy.docking-gui-reservation-created",
    ship_bounds.width,
    ship_bounds.height
  }
end

local function destroy_gui(player, expected_frame)
  local frame = player.gui.screen[FRAME_NAME]
  if expected_frame and valid(frame) and frame ~= expected_frame then return end
  if valid(frame) then frame.destroy() end
  if storage.stellar_energy_docking and storage.stellar_energy_docking.gui then
    storage.stellar_energy_docking.gui[player.index] = nil
  end
end

local function add_button(parent, name, caption, action, unit_number, tooltip)
  local button = parent.add{
    type = "button",
    name = name,
    caption = caption,
    tooltip = tooltip
  }
  button.tags = {
    se_docking_action = action,
    unit_number = unit_number
  }
  return button
end

local function refresh_ship_node_index(force)
  if not valid(force) then return end
  for _, platform in pairs(force.platforms) do
    if valid(platform) and valid(platform.surface) then
      local entities = platform.surface.find_entities_filtered{name = SHIP_CLAMP}
      for _, entity in pairs(entities) do
        ensure_node(entity)
      end
    end
  end
end

local function get_ship_node_options(station_entry)
  local ids = {}
  local choices = {}
  local station_platform = station_entry and station_entry.platform
  if not valid(station_platform) then
    return ids, {{"stellar-energy.docking-gui-select-ship-id"}}
  end

  for id, entry in pairs(get_state().nodes_by_id) do
    if entry.kind == "ship" and valid(entry.entity) then
      entry.platform = get_platform(entry.entity)
      if valid(entry.platform)
        and entry.platform.force.index == station_platform.force.index
        and entry.platform.index ~= station_platform.index
        and not (get_state().docks and get_state().docks[entry.platform.index]) then
        choices[#choices + 1] = {
          id = id,
          name = entry.platform.name
        }
      end
    end
  end

  table.sort(choices, function(a, b) return a.id < b.id end)

  local items = {{"stellar-energy.docking-gui-select-ship-id"}}
  for _, choice in ipairs(choices) do
    ids[#ids + 1] = choice.id
    items[#items + 1] = choice.id .. " — " .. choice.name
  end
  return ids, items
end

local function update_target_dropdown(dropdown, station_entry)
  if not valid(dropdown) or not station_entry then return end

  local ids, items = get_ship_node_options(station_entry)
  dropdown.items = items
  local tags = dropdown.tags or {}
  tags.se_docking_action = "target-selection"
  tags.unit_number = station_entry.entity.unit_number
  tags.target_ids = ids
  dropdown.tags = tags

  local selected_index = 1
  for index, id in ipairs(ids) do
    if id == station_entry.target_id then
      selected_index = index + 1
      break
    end
  end
  dropdown.selected_index = selected_index
end

local function open_gui(player, entity, message)
  if not valid(player) or not valid(entity) then return end
  local entry = ensure_node(entity)
  if not entry then return end
  refresh_ship_node_index(entity.force)

  local old = player.gui.screen[FRAME_NAME]
  if valid(old) then old.destroy() end

  local frame = player.gui.screen.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "vertical"
  }
  frame.auto_center = true
  frame.style.padding = 12

  local titlebar = frame.add{
    type = "flow",
    name = "se_docking_titlebar",
    direction = "horizontal"
  }
  local title = titlebar.add{
    type = "label",
    caption = entry.kind == "ship"
      and {"stellar-energy.docking-gui-ship-node"}
      or {"stellar-energy.docking-gui-station-node"},
    style = "subheader_label"
  }
  title.style.horizontally_stretchable = true
  add_button(
    titlebar, "se_docking_close", "×", "close", entity.unit_number,
    {"stellar-energy.docking-gui-close"}
  )

  frame.add{
    type = "label",
    caption = {"stellar-energy.docking-gui-node-id", entry.id}
  }

  if entry.kind == "ship" then
    local platform = entry.platform
    frame.add{
      type = "label",
      caption = {
        "stellar-energy.docking-gui-platform",
        valid(platform) and platform.name or "?"
      }
    }
    frame.add{
      type = "label",
      caption = {"stellar-energy.docking-gui-ship-help"}
    }
  else
    frame.add{
      type = "label",
      caption = {"stellar-energy.docking-gui-target"}
    }
    local target = frame.add{
      type = "drop-down",
      name = "se_docking_target_id",
      items = {{"stellar-energy.docking-gui-select-ship-id"}},
      selected_index = 1,
      enabled = entry.docked_platform_index == nil
    }
    target.style.minimal_width = 260
    update_target_dropdown(target, entry)

    local actions = frame.add{type = "flow", direction = "horizontal"}
    add_button(
      actions, "se_docking_apply_target",
      {"stellar-energy.docking-gui-apply"},
      "set-target", entity.unit_number
    )
    add_button(
      actions, "se_docking_clear_target",
      {"stellar-energy.docking-gui-clear"},
      "clear-target", entity.unit_number
    )

    local reservation = get_state().reservations[entity.unit_number]
    local size_label = frame.add{
      type = "label",
      name = "se_docking_reserved_size",
      caption = reservation and {
        "stellar-energy.docking-gui-reserved-size",
        reservation.width,
        reservation.height
      } or ""
    }
    size_label.visible = reservation ~= nil

    local waiting_label = frame.add{
      type = "label",
      name = "se_docking_waiting",
      caption = reservation and {
        "stellar-energy.docking-gui-waiting",
        reservation.ship_node_id
      } or ""
    }
    waiting_label.visible = reservation ~= nil

    local empty_label = frame.add{
      type = "label",
      name = "se_docking_no_reservation",
      caption = {"stellar-energy.docking-gui-no-reservation"}
    }
    empty_label.visible = reservation == nil

    local dock_button = frame.add{
      type = "button",
      name = "se_docking_commit",
      caption = {"stellar-energy.docking-gui-dock"},
      enabled = reservation ~= nil
    }
    dock_button.tags = {
      se_docking_action = "dock",
      unit_number = entity.unit_number
    }

    local docked_label = frame.add{
      type = "label",
      name = "se_docking_docked",
      caption = {"stellar-energy.docking-gui-docked"}
    }
    docked_label.visible = entry.docked_platform_index ~= nil
    dock_button.visible = entry.docked_platform_index == nil

    local undock_button = frame.add{
      type = "button",
      name = "se_docking_undock",
      caption = {"stellar-energy.docking-gui-undock"},
      visible = entry.docked_platform_index ~= nil
    }
    undock_button.tags = {
      se_docking_action = "undock",
      unit_number = entity.unit_number
    }
  end

  local status = frame.add{
    type = "label",
    name = "se_docking_status",
    caption = message or ""
  }
  status.style.single_line = false
  status.style.maximal_width = 380

  storage.stellar_energy_docking.gui[player.index] = {
    entity = entity,
    unit_number = entity.unit_number
  }
  player.opened = frame
end

local function refresh_open_gui(player, entity, message)
  if not valid(player) or not valid(entity) then return end
  local frame = player.gui.screen[FRAME_NAME]
  if not valid(frame) then
    open_gui(player, entity, message)
    return
  end

  local entry = ensure_node(entity)

  if entry.kind == "station" then
    update_target_dropdown(frame["se_docking_target_id"], entry)
    local target = frame["se_docking_target_id"]
    if valid(target) then target.enabled = entry.docked_platform_index == nil end
  end

  local reservation = get_state().reservations[entity.unit_number]
  local docked = entry.docked_platform_index ~= nil
    and get_state().docks
    and get_state().docks[entry.docked_platform_index] ~= nil
  local dock_button = frame["se_docking_commit"]
  local docked_label = frame["se_docking_docked"]
  local undock_button = frame["se_docking_undock"]
  if valid(dock_button) then
    dock_button.visible = entry.kind == "station" and not docked
    dock_button.enabled = reservation ~= nil and not docked
  end
  if valid(docked_label) then docked_label.visible = docked == true end
  if valid(undock_button) then
    undock_button.visible = entry.kind == "station" and docked
    undock_button.enabled = docked == true
  end

  local size_label = frame["se_docking_reserved_size"]
  local waiting_label = frame["se_docking_waiting"]
  local empty_label = frame["se_docking_no_reservation"]

  if valid(size_label) then
    size_label.visible = reservation ~= nil
    size_label.caption = reservation and {
      "stellar-energy.docking-gui-reserved-size",
      reservation.width,
      reservation.height
    } or ""
  end
  if valid(waiting_label) then
    waiting_label.visible = reservation ~= nil
    waiting_label.caption = reservation and {
      "stellar-energy.docking-gui-waiting",
      reservation.ship_node_id
    } or ""
  end
  if valid(empty_label) then empty_label.visible = reservation == nil end

  local status = frame["se_docking_status"]
  if valid(status) then status.caption = message or "" end
end

local function report_to_player(player, message)
  if not valid(player) then return end
  local frame = player.gui.screen[FRAME_NAME]
  local label = valid(frame) and frame["se_docking_status"]
  if valid(label) then
    label.caption = message
  else
    player.print(message)
  end
end

local function get_entry_by_unit(unit_number)
  return get_state().nodes_by_unit[unit_number]
end

local function clear_node_target(station_node)
  local entry = ensure_node(station_node)
  if not entry then return end
  clear_reservation(station_node.unit_number)
  entry.target_id = nil
  entry.reservation = nil
end

local function set_node_target(player, station_node, target_id)
  local ship_entry = resolve_node(target_id)
  if not ship_entry or ship_entry.kind ~= "ship" then
    report_to_player(player, {"stellar-energy.docking-gui-target-invalid"})
    return false
  end

  local ok, message = create_reservation(station_node, ship_entry)
  report_to_player(player, message)
  if ok then
    -- Refresh the station-node panel with the confirmed target and reserved size.
    refresh_open_gui(player, station_node, message)
  end
  return ok
end

function M.on_custom_input(event)
  local player = game.get_player(event.player_index)
  if not valid(player) or event.in_gui then return end

  -- Mouse-button custom inputs can also be raised for GUI clicks. Do not
  -- treat clicks on our close button, dropdowns, or any other open window
  -- as world clicks on docking nodes.
  if player.opened then return end

  local selected = nil

  -- Prefer the currently selected world entity. This also works in remote
  -- platform view, where player.surface may still refer to the character's
  -- physical surface.
  local candidate = player.selected
  if valid(candidate)
    and (node_kind(candidate) or candidate.name == SHIP_HUB_PROXY)
    and event.cursor_position then
    local dx = math.abs(candidate.position.x - event.cursor_position.x)
    local dy = math.abs(candidate.position.y - event.cursor_position.y)
    if dx <= 0.75 and dy <= 0.75 then selected = candidate end
  end

  -- Fallback for cases where the selection cache has not updated yet. Use a
  -- small area around the mouse point rather than an exact-position query.
  if not node_kind(selected)
    and not (valid(selected) and selected.name == SHIP_HUB_PROXY)
    and valid(player.surface) and event.cursor_position then
    local p = event.cursor_position
    local found = player.surface.find_entities_filtered{
      area = {
        {x = p.x - 0.5, y = p.y - 0.5},
        {x = p.x + 0.5, y = p.y + 0.5}
      },
      name = {STATION_CLAMP, SHIP_CLAMP, SHIP_HUB_PROXY},
      limit = 1
    }
    selected = found and found[1] or nil
  end

  if valid(selected) and selected.name == SHIP_HUB_PROXY then
    -- The proxy exposes the original platform hub inventory. Opening the
    -- proxy directly uses Factorio's native inventory GUI for that same data.
    player.opened = selected
    return
  end

  if not node_kind(selected) then return end
  open_gui(player, selected)
end

function M.on_gui_click(event)
  local element = event.element
  if not valid(element) then return false end
  local tags = element.tags
  local action = tags and tags.se_docking_action
  if not action then return false end

  local player = game.get_player(event.player_index)
  if not valid(player) then return true end

  if action == "close" then
    local frame = player.gui.screen[FRAME_NAME]
    player.opened = nil
    destroy_gui(player, frame)
    return true
  end

  local entry = get_entry_by_unit(tags.unit_number)
  local entity = entry and entry.entity
  if not valid(entity) then
    report_to_player(player, {"stellar-energy.docking-gui-node-missing"})
    return true
  end

  if action == "dock" and entry.kind == "station" then
    dock_ship(player, entity)
    return true
  elseif action == "undock" and entry.kind == "station" then
    undock_ship(player, entity)
    return true
  elseif action == "clear-target" then
    if entry.docked_platform_index then
      report_to_player(player, {"stellar-energy.docking-gui-cannot-clear-while-docked"})
      return true
    end
    clear_node_target(entity)
    refresh_open_gui(player, entity, {"stellar-energy.docking-gui-zone-cleared"})
    return true
  elseif action == "set-target" and entry.kind == "station" then
    if entry.docked_platform_index then
      report_to_player(player, {"stellar-energy.docking-gui-already-docked"})
      return true
    end
    local frame = player.gui.screen[FRAME_NAME]
    local dropdown = valid(frame) and frame["se_docking_target_id"]
    local ids = valid(dropdown) and dropdown.tags and dropdown.tags.target_ids or {}
    local selected_index = valid(dropdown) and dropdown.selected_index or 0
    local target_id = selected_index > 1 and ids[selected_index - 1] or nil
    if not target_id then
      report_to_player(player, {"stellar-energy.docking-gui-select-valid-ship"})
      return true
    end
    set_node_target(player, entity, target_id)
    return true
  end

  return true
end

function M.on_gui_closed(event)
  local element = event.element
  if not valid(element) or element.name ~= FRAME_NAME then return false end

  local player = game.get_player(event.player_index)
  if valid(player) then
    local current = player.gui.screen[FRAME_NAME]
    if valid(current) and current ~= element then return true end
    destroy_gui(player, element)
  end
  return true
end

local ensure_direction_visual

ensure_direction_visual = function(entry)
  if not entry then return end

  -- The artwork itself permanently shows the connector direction. Remove
  -- legacy directional overlay lines left by older versions of the mod.
  destroy_render(entry.direction_render_id)
  entry.direction_render_id = nil
  entry.render_direction = nil
end

local function entity_inside_footprint(entity, tile_lookup)
  if not valid(entity) or not tile_lookup then return false end
  if entity.type == "character" or entity.type == "resource"
    or entity.type == "space-platform-hub"
    or entity.name == "space-platform-hub" then
    return false
  end

  local center_x = math.floor(entity.position.x)
  local center_y = math.floor(entity.position.y)
  if entity.type == "asteroid-collector" or entity.type == "thruster" then
    return tile_lookup[tile_key(center_x, center_y)] == true
  end

  local ok, box = pcall(function() return entity.bounding_box end)
  if not ok or not box then
    return tile_lookup[tile_key(center_x, center_y)] == true
  end

  local min_x = math.floor(box.left_top.x)
  local max_x = math.ceil(box.right_bottom.x) - 1
  local min_y = math.floor(box.left_top.y)
  local max_y = math.ceil(box.right_bottom.y) - 1

  for x = min_x, max_x do
    for y = min_y, max_y do
      if not tile_lookup[tile_key(x, y)] then return false end
    end
  end
  return true
end

local function entity_overlaps_tile_lookup(entity, lookup)
  if not valid(entity) or not lookup then return false end

  local ok, box = pcall(function() return entity.bounding_box end)
  if not ok or not box then
    return lookup[tile_key(math.floor(entity.position.x), math.floor(entity.position.y))] == true
  end

  local min_x = math.floor(box.left_top.x)
  local max_x = math.ceil(box.right_bottom.x) - 1
  local min_y = math.floor(box.left_top.y)
  local max_y = math.ceil(box.right_bottom.y) - 1

  for x = min_x, max_x do
    for y = min_y, max_y do
      if lookup[tile_key(x, y)] then return true end
    end
  end
  return false
end

local function get_docked_zone_for_entity(entity)
  if not valid(entity) then return nil end
  local state = get_state()
  for _, dock in pairs(state.docks or {}) do
    if dock.destination_surface_index == entity.surface.index then
      local lookup = dock.tile_lookup
      if not lookup then
        lookup = {}
        for _, tile in ipairs(dock.tile_positions or {}) do
          lookup[tile_key(tile.x, tile.y)] = true
        end
      end
      if entity_overlaps_tile_lookup(entity, lookup) then
        return dock, lookup
      end
    end
  end
  return nil
end

local function handle_built_ghost(event)
  local ghost = event.entity
  if not valid(ghost) then return end
  if ghost.type ~= "entity-ghost" and ghost.type ~= "tile-ghost" then return end

  -- Player and robot ghost placement events are separate from the platform's
  -- completed-build event. Remove a ghost immediately if it overlaps a dock.
  if get_docked_zone_for_entity(ghost) then
    ghost.destroy()
  end
end

local function handle_marked_for_deconstruction(event)
  local entity = event.entity
  if not valid(entity) then return end

  local dock = get_docked_zone_for_entity(entity)
  if not dock then return end

  -- Cancel entity and ghost deconstruction immediately if any part of the
  -- selected object overlaps the occupied dock footprint.
  entity.cancel_deconstruction(entity.force, event.player_index)
end

local function handle_pre_ghost_deconstructed(event)
  local ghost = event.ghost
  if not valid(ghost) then return end

  local dock = get_docked_zone_for_entity(ghost)
  if not dock then return end

  ghost.cancel_deconstruction(ghost.force, event.player_index)
end

local function handle_player_deconstructed_area(event)
  local surface = event.surface
  if not valid(surface) then return end

  local player = game.get_player(event.player_index)
  if not valid(player) then return end

  local area = event.area
  local state = get_state()

  for _, dock in pairs(state.docks or {}) do
    if dock.destination_surface_index == surface.index then
      -- Cancel only the cells inside the docked ship footprint. A larger
      -- deconstruction-planner selection remains active outside this zone.
      for _, tile in ipairs(dock.tile_positions or {}) do
        local inside = tile.x < area.right_bottom.x
          and tile.x + 1 > area.left_top.x
          and tile.y < area.right_bottom.y
          and tile.y + 1 > area.left_top.y

        if inside then
          surface.cancel_deconstruct_area{
            area = {
              left_top = {x = tile.x, y = tile.y},
              right_bottom = {x = tile.x + 1, y = tile.y + 1}
            },
            force = player.force,
            player = player
          }
        end
      end
    end
  end
end

local function collect_clone_source_positions(source_surface, source_bounds, tile_lookup)
  local entities = source_surface.find_entities_filtered{
    area = {
      {x = source_bounds.left, y = source_bounds.top},
      {x = source_bounds.right, y = source_bounds.bottom}
    }
  }

  local positions = {}
  local seen = {}
  for _, entity in pairs(entities or {}) do
    if entity_inside_footprint(entity, tile_lookup) then
      local x = math.floor(entity.position.x)
      local y = math.floor(entity.position.y)
      local key = tile_key(x, y)
      if tile_lookup[key] and not seen[key] then
        seen[key] = true
        positions[#positions + 1] = {x = x, y = y}
      end
    end
  end
  return positions
end

local function rollback_docking_copy(capture, destination_surface, reservation, force)
  for _, entity in ipairs(capture and capture.entities or {}) do
    if valid(entity) then entity.destroy() end
  end

  local empty_tiles = {}
  for _, tile in ipairs(reservation.tile_positions or {}) do
    empty_tiles[#empty_tiles + 1] = {
      name = "empty-space",
      position = {x = tile.x, y = tile.y}
    }
  end
  if #empty_tiles > 0 then
    destination_surface.set_tiles(empty_tiles, false, false, false)
  end

  reservation.blocker_positions = create_blockers(
    destination_surface, force, reservation.tile_positions
  )
end

local function perform_docking(player, station_node)
  local state = get_state()
  state.docks = state.docks or {}

  local station_entry = ensure_node(station_node)
  local reservation = station_entry and state.reservations[station_node.unit_number]
  if not reservation then
    return false, {"stellar-energy.docking-gui-reservation-required"}
  end

  local ship_entry = resolve_node(reservation.ship_node_id)
  local ship_node = ship_entry and ship_entry.entity
  local ship_platform = ship_entry and ship_entry.platform
  local station_platform = get_platform(station_node)

  if not valid(station_platform) or not valid(ship_platform) or not valid(ship_node) then
    return false, {"stellar-energy.docking-gui-node-missing"}
  end
  if state.docks[ship_platform.index] then
    return false, {"stellar-energy.docking-gui-already-docked"}
  end
  if reservation.station_platform_index ~= station_platform.index
    or reservation.ship_platform_index ~= ship_platform.index
    or reservation.surface_index ~= station_platform.surface.index then
    return false, {"stellar-energy.docking-gui-reservation-stale"}
  end

  local station_location = station_platform.space_location
  local ship_location = ship_platform.space_location
  if not station_location or not ship_location
    or station_location.name ~= ship_location.name then
    return false, {"stellar-energy.docking-gui-platforms-not-together"}
  end

  local source_surface = ship_platform.surface
  local destination_surface = station_platform.surface
  if not valid(source_surface) or not valid(destination_surface) then
    return false, {"stellar-energy.docking-gui-no-platform"}
  end

  -- Verify that the source footprint has not changed since the berth was
  -- reserved. Never dock a platform using a stale preview.
  local current_bounds, current_tiles, current_lookup = get_foundation_bounds(source_surface)
  if not current_bounds or not current_tiles
    or #current_tiles ~= #(reservation.ship_tile_positions or {}) then
    return false, {"stellar-energy.docking-gui-reservation-stale"}
  end
  for _, tile in ipairs(reservation.ship_tile_positions) do
    if not current_lookup[tile_key(tile.x, tile.y)] then
      return false, {"stellar-energy.docking-gui-reservation-stale"}
    end
  end

  local source_positions = collect_clone_source_positions(
    source_surface, current_bounds, current_lookup
  )
  if #source_positions == 0 then
    return false, {"stellar-energy.docking-gui-no-copyable-entities"}
  end

  -- Remove the temporary blockers only after all preflight checks passed.
  remove_reservation_blockers(destination_surface, reservation)

  local platform_tiles = {}
  for _, tile in ipairs(reservation.tile_positions) do
    platform_tiles[#platform_tiles + 1] = {
      name = "space-platform-foundation",
      position = {x = tile.x, y = tile.y}
    }
  end

  local tiles_ok, tiles_error = pcall(function()
    destination_surface.request_to_generate_chunks(
      reservation.area.left_top,
      math.ceil(math.max(reservation.width, reservation.height) / 32) + 2
    )
    destination_surface.force_generate_chunk_requests()
    destination_surface.set_tiles(platform_tiles, false, false, false)
  end)
  if not tiles_ok then
    reservation.blocker_positions = create_blockers(
      destination_surface, station_node.force, reservation.tile_positions
    )
    return false, {"stellar-energy.docking-gui-copy-failed", tostring(tiles_error)}
  end

  local capture = {
    source_surface = source_surface,
    destination_surface = destination_surface,
    entities = {},
    by_source_unit = {}
  }
  active_clone_capture = capture
  local clone_ok, clone_error = pcall(function()
    source_surface.clone_brush{
      source_offset = {x = 0, y = 0},
      destination_offset = reservation.offset,
      destination_surface = destination_surface,
      destination_force = station_node.force,
      clone_tiles = false,
      clone_entities = true,
      clone_decoratives = false,
      clear_destination_entities = false,
      clear_destination_decoratives = false,
      expand_map = true,
      source_positions = source_positions
    }
  end)
  active_clone_capture = nil

  local cloned_ship_node = capture.by_source_unit[ship_node.unit_number]
  if not clone_ok or not valid(cloned_ship_node) then
    rollback_docking_copy(capture, destination_surface, reservation, station_node.force)
    return false, {
      "stellar-energy.docking-gui-copy-failed",
      tostring(clone_error or "ship docking node was not cloned")
    }
  end

  -- Keep the real platform hub on the hidden source platform. On the
  -- station-side copy, create a visual proxy that forwards inserter/player
  -- inventory operations to the original hub_main inventory.
  local source_hub = ship_platform.hub
  if not valid(source_hub) then
    rollback_docking_copy(capture, destination_surface, reservation, station_node.force)
    return false, {"stellar-energy.docking-gui-copy-failed", "original platform hub is missing"}
  end

  local proxy_ok, ship_hub_proxy = pcall(function()
    local proxy = destination_surface.create_entity{
      name = SHIP_HUB_PROXY,
      position = {
        x = source_hub.position.x + reservation.offset.x,
        y = source_hub.position.y + reservation.offset.y
      },
      force = station_node.force,
      create_build_effect_smoke = false
    }
    if not valid(proxy) then
      error("proxy-container could not be created at the copied hub position")
    end

    proxy.proxy_target_entity = source_hub
    proxy.proxy_target_inventory = defines.inventory.hub_main

    -- Validate that the engine exposes the remote inventory through the
    -- proxy before hiding the original platform. This also safely rejects
    -- unsupported cross-surface proxy targets instead of losing access.
    local proxy_inventory = proxy.get_inventory(defines.inventory.proxy_main)
    if not valid(proxy_inventory) then
      proxy.destroy()
      error("proxy-container did not expose the original hub inventory")
    end

    return proxy
  end)

  if not proxy_ok or not valid(ship_hub_proxy) then
    rollback_docking_copy(capture, destination_surface, reservation, station_node.force)
    return false, {
      "stellar-energy.docking-gui-copy-failed",
      tostring(ship_hub_proxy or "ship hub proxy creation failed")
    }
  end
  capture.entities[#capture.entities + 1] = ship_hub_proxy

  -- Do not clone a second native platform hub onto the station surface.
  -- The original ship hub remains intact and is now exposed by the proxy.
  local original_paused = ship_platform.paused
  local original_hidden = ship_platform.hidden
  local hide_ok, hide_error = pcall(function()
    ship_platform.paused = true
    ship_platform.hidden = true
    ship_platform.force.set_surface_hidden(source_surface, true)
  end)
  if not hide_ok then
    rollback_docking_copy(capture, destination_surface, reservation, station_node.force)
    ship_platform.paused = original_paused
    ship_platform.hidden = original_hidden
    pcall(function()
      ship_platform.force.set_surface_hidden(source_surface, false)
    end)
    return false, {"stellar-energy.docking-gui-hide-failed", tostring(hide_error)}
  end

  local copied_unit_numbers = {}
  local copied_entities = {}
  for _, entity in ipairs(capture.entities) do
    if valid(entity) then
      if entity.unit_number then
        copied_unit_numbers[#copied_unit_numbers + 1] = entity.unit_number
      end
      copied_entities[#copied_entities + 1] = {
        unit_number = entity.unit_number,
        name = entity.name,
        position = {x = entity.position.x, y = entity.position.y}
      }
    end
  end

  local copied_ship_entry = ensure_node(cloned_ship_node)
  if copied_ship_entry then
    copied_ship_entry.direction = ship_entry.direction
    copied_ship_entry.docked_copy_of = ship_entry.id
    destroy_render(copied_ship_entry.direction_render_id)
    copied_ship_entry.direction_render_id = nil
    ensure_direction_visual(copied_ship_entry)
  end

  state.docks[ship_platform.index] = {
    ship_platform_index = ship_platform.index,
    station_platform_index = station_platform.index,
    station_node_unit_number = station_node.unit_number,
    ship_node_id = ship_entry.id,
    ship_node_unit_number = ship_node.unit_number,
    source_surface_index = source_surface.index,
    destination_surface_index = destination_surface.index,
    source_offset = {x = 0, y = 0},
    destination_offset = {x = reservation.offset.x, y = reservation.offset.y},
    tile_positions = reservation.tile_positions,
    tile_lookup = reservation.tile_lookup,
    tile_render_ids = reservation.tile_render_ids,
    area = reservation.area,
    copied_entity_unit_numbers = copied_unit_numbers,
    copied_entities = copied_entities,
    original_paused = original_paused,
    original_hidden = original_hidden,
    hub_proxy_unit_number = ship_hub_proxy.unit_number,
    created_tick = game.tick
  }

  station_entry.docked_platform_index = ship_platform.index
  station_entry.target_id = ship_entry.id
  start_probe_animation(station_entry, "docking")
  ship_entry.docked = true
  ship_entry.docked_platform_index = ship_platform.index

  remove_reservation_blockers(destination_surface, reservation)
  destroy_render(reservation.connector_render_id)
  destroy_render(reservation.label_render_id)
  state.reservations[station_node.unit_number] = nil
  station_entry.reservation = nil
  return true, {"stellar-energy.docking-gui-docked"}
end

dock_ship = function(player, station_node)
  local ok, message = perform_docking(player, station_node)
  report_to_player(player, message)
  if ok then
    refresh_open_gui(player, station_node, message)
  end
  return ok
end

local function perform_undocking(station_node)
  local state = get_state()
  local station_entry = ensure_node(station_node)
  local ship_index = station_entry and station_entry.docked_platform_index
  local dock = ship_index and state.docks and state.docks[ship_index]
  if not dock then
    return false, {"stellar-energy.docking-gui-not-docked"}
  end

  local ship_platform = station_node.force.platforms[dock.ship_platform_index]
  local source_surface = game.surfaces[dock.source_surface_index]
  local destination_surface = game.surfaces[dock.destination_surface_index]
  if not valid(ship_platform) or not valid(source_surface) or not valid(destination_surface) then
    return false, {"stellar-energy.docking-gui-undock-failed"}
  end

  -- Destroy only the entities created for this docking copy. The station's
  -- own core and any unrelated structures are never touched.
  local copied_by_unit = {}
  for _, unit_number in ipairs(dock.copied_entity_unit_numbers or {}) do
    copied_by_unit[unit_number] = true
  end

  local copied_entities = dock.copied_entities
  if not copied_entities then
    copied_entities = {}
    for unit_number in pairs(copied_by_unit) do
      copied_entities[#copied_entities + 1] = {unit_number = unit_number}
    end
  end

  local search_area = dock.area
  if not search_area then
    local left, top = math.huge, math.huge
    local right, bottom = -math.huge, -math.huge
    for _, tile in ipairs(dock.tile_positions or {}) do
      left = math.min(left, tile.x)
      top = math.min(top, tile.y)
      right = math.max(right, tile.x + 1)
      bottom = math.max(bottom, tile.y + 1)
    end
    if left == math.huge then
      return false, {"stellar-energy.docking-gui-undock-failed"}
    end
    search_area = {
      left_top = {x = left, y = top},
      right_bottom = {x = right, y = bottom}
    }
  end

  local entities_in_berth = destination_surface.find_entities_filtered{area = search_area}
  local entities_by_unit = {}
  for _, entity in pairs(entities_in_berth or {}) do
    if valid(entity) and entity.unit_number then
      entities_by_unit[entity.unit_number] = entity
    end
  end

  for _, copied in ipairs(copied_entities) do
    local entity = copied.unit_number and entities_by_unit[copied.unit_number] or nil
    if not valid(entity) and copied.name and copied.position then
      entity = destination_surface.find_entity(copied.name, copied.position)
    end

    if valid(entity) then
      local copied_entry = entity.unit_number and state.nodes_by_unit[entity.unit_number]
      if copied_entry then
        destroy_render(copied_entry.direction_render_id)
        state.nodes_by_id[copied_entry.id] = nil
        state.nodes_by_unit[entity.unit_number] = nil
      end
      entity.destroy()
    end
  end

  -- The berth is returned to empty space only after the copied ship and its
  -- proxy hub have been removed. The original hub inventory remains untouched.
  local empty_tiles = {}
  for _, tile in ipairs(dock.tile_positions or {}) do
    empty_tiles[#empty_tiles + 1] = {
      name = "empty-space",
      position = {x = tile.x, y = tile.y}
    }
  end
  if #empty_tiles > 0 then
    destination_surface.set_tiles(empty_tiles, false, false, false)
  end

  ship_platform.paused = dock.original_paused == true
  ship_platform.hidden = dock.original_hidden == true
  pcall(function()
    ship_platform.force.set_surface_hidden(source_surface, false)
  end)

  local original_ship_entry = resolve_node(dock.ship_node_id)
  if original_ship_entry then
    original_ship_entry.docked = nil
    original_ship_entry.docked_platform_index = nil
  end

  -- Keep the selected ship node as the station's target. Once the copied
  -- ship has been removed and the berth tiles are empty again, recreate the
  -- same reservation so the berth remains marked and protected for reuse.
  station_entry.docked_platform_index = nil
  station_entry.reservation = nil
  state.docks[ship_index] = nil
  start_probe_animation(station_entry, "undocking")

  if original_ship_entry then
    local reservation_ok, reservation_message =
      create_reservation(station_node, original_ship_entry)
    if not reservation_ok then
      station_entry.target_id = original_ship_entry.id
      return true, reservation_message
    end
    for _, render_id in ipairs(dock.tile_render_ids or {}) do
      destroy_render(render_id)
    end
  end

  return true, {"stellar-energy.docking-gui-undocked"}
end

undock_ship = function(player, station_node)
  local ok, message = perform_undocking(station_node)
  report_to_player(player, message)
  if ok then
    refresh_open_gui(player, station_node, message)
  end
  return ok
end

local function cleanup_stale_nodes()
  local state = get_state()
  for unit_number, entry in pairs(state.nodes_by_unit) do
    if not valid(entry.entity) then
      if entry.kind == "station" then
        clear_reservation(unit_number)
      elseif entry.kind == "ship" then
        -- If a ship node is mined, release every station berth that points to
        -- its ID. A removed node must never leave a permanent invisible lock.
        for station_unit, station_entry in pairs(state.nodes_by_unit) do
          if station_entry.kind == "station" and station_entry.target_id == entry.id then
            clear_reservation(station_unit)
            station_entry.target_id = nil
            station_entry.reservation = nil
          end
        end
      end
      destroy_render(entry.direction_render_id)
      destroy_render(entry.probes_render_id)
      state.probes_animations_active[unit_number] = nil
      state.nodes_by_unit[unit_number] = nil
      state.nodes_by_id[entry.id] = nil
    end
  end
end


local function entity_intersects_tile_lookup(entity, lookup)
  if not valid(entity) or not lookup then return false end

  local ok, box = pcall(function() return entity.bounding_box end)
  if not ok or not box then
    return lookup[tile_key(math.floor(entity.position.x), math.floor(entity.position.y))] == true
  end

  local min_x = math.floor(box.left_top.x)
  local max_x = math.ceil(box.right_bottom.x) - 1
  local min_y = math.floor(box.left_top.y)
  local max_y = math.ceil(box.right_bottom.y) - 1

  for x = min_x, max_x do
    for y = min_y, max_y do
      if lookup[tile_key(x, y)] then return true end
    end
  end
  return false
end

local function is_permanent_station_platform(platform)
  if not valid(platform) then return false end
  local station_index = storage.stellar_energy_station_created
    and storage.stellar_energy_station_created[platform.force.index]
  return platform.name == STATION_NAME
    and station_index == platform.index
    and platform.space_location
    and platform.space_location.name == "stellar-orbit"
end

local function station_has_docked_ship(platform)
  if not is_permanent_station_platform(platform) then return false end

  local docks = get_state().docks or {}
  for _, dock in pairs(docks) do
    if dock.station_platform_index == platform.index then
      return true
    end
  end
  return false
end

local function create_station_floor_ghost(surface, position, force)
  if not valid(surface) or not position or not valid(force) then return end
  local tile = surface.get_tile(position)
  if tile.name ~= "space-platform-foundation" then return end
  if tile.has_tile_ghost(force) then return end

  surface.create_entity{
    name = "tile-ghost",
    position = position,
    inner_name = "stellar-station-foundation",
    force = force,
    expires = false
  }
end

local function is_docked_ship_tile(platform, position)
  if not valid(platform) or not position then return false end
  local state = get_state()
  local key = tile_key(position.x, position.y)
  for _, dock in pairs(state.docks or {}) do
    if dock.destination_surface_index == platform.surface.index then
      if dock.tile_lookup and dock.tile_lookup[key] then return true end
      for _, tile in ipairs(dock.tile_positions or {}) do
        if tile.x == position.x and tile.y == position.y then return true end
      end
    end
  end
  return false
end

local function ensure_station_floor_ghosts(platform)
  if not is_permanent_station_platform(platform) or not valid(platform.surface) then return end

  local state = get_state()
  state.floor_seeded = state.floor_seeded or {}
  state.floor_migration_version = state.floor_migration_version or {}

  -- This migration has its own version because older saves can already have
  -- floor_seeded=true while still containing legacy standalone floor tiles.
  if (state.floor_migration_version[platform.index] or 0) < 2 then
    local covered = platform.surface.find_tiles_filtered{name = "stellar-station-foundation"}
    for _, tile in pairs(covered or {}) do
      if not is_docked_ship_tile(platform, tile.position)
        and platform.surface.get_hidden_tile(tile.position) ~= "space-platform-foundation" then
        platform.surface.set_hidden_tile(tile.position, "space-platform-foundation")
      end
    end
    state.floor_migration_version[platform.index] = 2
  end

  -- Seed missing upper-floor ghosts once. Existing Stellar floor tiles are
  -- retained; their hidden vanilla structural foundation is repaired above.
  if state.floor_seeded[platform.index] then return end

  local foundations = platform.surface.find_tiles_filtered{name = "space-platform-foundation"}
  for _, tile in pairs(foundations or {}) do
    if not is_docked_ship_tile(platform, tile.position) then
      create_station_floor_ghost(platform.surface, tile.position, platform.force)
    end
  end

  state.floor_seeded[platform.index] = true
end

local function scan_nodes()
  local state = get_state()
  cleanup_stale_nodes()

  for _, force in pairs(game.forces) do
    for _, platform in pairs(force.platforms) do
      if valid(platform) and valid(platform.surface) then
        ensure_station_floor_ghosts(platform)
        local platform_bounds, _, platform_tile_lookup =
          get_foundation_bounds(platform.surface)

        for _, name in ipairs({STATION_CLAMP, SHIP_CLAMP}) do
          local entities = platform.surface.find_entities_filtered{name = name}
          for _, entity in pairs(entities) do
            entity.rotatable = false
            local entry = ensure_node(entity)
            if entry then
              if platform_bounds then
                migrate_legacy_node_position(
                  entity, entry, platform_bounds, platform_tile_lookup
                )
              end
              ensure_direction_visual(entry)
              ensure_probe_visual(entry)
            end
          end
        end
      end
    end
  end
end


local function handle_built_tile(event)
  local platform = event.platform
  if not valid(platform) or not valid(platform.surface) then return end

  local state = get_state()
  local is_station = is_permanent_station_platform(platform)
  local placed_tile_name = event.tile and event.tile.name
  local vanilla_foundation = "space-platform-foundation"
  local stellar_floor = "stellar-station-foundation"

  local restore = {}
  local floor_ghost_positions = {}
  local restored_positions = {}
  local refund_counts = {}

  local function add_refund(item_name, count)
    if item_name and count and count > 0 then
      refund_counts[item_name] = (refund_counts[item_name] or 0) + count
    end
  end

  local function restore_tile(old)
    local p = old.position
    local key = tile_key(p.x, p.y)
    if restored_positions[key] then return end
    restored_positions[key] = true
    local previous_name = old.old_tile and old.old_tile.name or "empty-space"
    restore[#restore + 1] = {name = previous_name, position = p}
  end

  local function is_reserved_position(position)
    for _, reservation in pairs(state.reservations) do
      local reserved = reservation.surface_index == platform.surface.index
      if reserved then
        if reservation.tile_lookup then
          reserved = reservation.tile_lookup[tile_key(position.x, position.y)] == true
        else
          reserved = position.x >= reservation.area.left_top.x
            and position.x < reservation.area.right_bottom.x
            and position.y >= reservation.area.left_top.y
            and position.y < reservation.area.right_bottom.y
        end
      end
      if reserved then return true end
    end
    return false
  end

  if is_station and station_has_docked_ship(platform) then
    -- A docked ship locks the complete station surface. Reject every tile
    -- placement, including both structural and Stellar Station cover tiles.
    for _, old in pairs(event.tiles or {}) do
      restore_tile(old)
      add_refund(event.item and event.item.name or placed_tile_name, 1)
    end
  else
    for _, old in pairs(event.tiles or {}) do
      local p = old.position
      if is_reserved_position(p) then
      -- A berth reservation protects both the structural base and its cover.
      restore_tile(old)
      add_refund(event.item and event.item.name or placed_tile_name, 1)

    elseif placed_tile_name == stellar_floor then
      -- The special floor is valid only on the permanent station and only
      -- while the vanilla platform foundation remains hidden underneath it.
      local hidden = platform.surface.get_hidden_tile(p)
      if not is_station or hidden ~= vanilla_foundation then
        restore_tile(old)
        add_refund(event.item and event.item.name or stellar_floor, 1)
      end

    elseif placed_tile_name == vanilla_foundation and is_station then
      -- A docked ship keeps its own vanilla deck. Only the permanent station's
      -- structural floor receives the Stellar Energy upper-layer request.
      if not is_docked_ship_tile(platform, p) then
        floor_ghost_positions[#floor_ghost_positions + 1] = p
      end

      end
    end
  end

  if #restore > 0 then
    platform.surface.set_tiles(restore, false, false, false)
  end

  for _, position in ipairs(floor_ghost_positions) do
    create_station_floor_ghost(platform.surface, position, platform.force)
  end

  -- Return rejected tiles to the actual hub. The native build event is raised
  -- after construction, so the event inventory is not used as a long-lived
  -- refund destination.
  local hub = valid(platform.hub) and platform.hub or nil
  local hub_inventory = valid(hub)
    and hub.get_inventory(defines.inventory.hub_main)
    or nil

  for item_name, count in pairs(refund_counts) do
    local inserted = 0
    if valid(hub_inventory) then
      inserted = hub_inventory.insert{name = item_name, count = count}
    end
    if inserted < count then
      platform.surface.spill_item_stack{
        position = valid(hub) and hub.position or {0, 0},
        stack = {name = item_name, count = count - inserted},
        force = platform.force,
        enable_looted = true
      }
    end
  end
end

local function handle_built_entity(event)
  local entity = event.entity
  local platform = event.platform
  if not valid(entity) or not valid(platform) then return end

  local state = get_state()

  if station_has_docked_ship(platform) then
    -- While any ship is docked, no entity or ghost may be built anywhere
    -- on Stellar Station. The platform build event runs after placement,
    -- so remove the entity immediately and return its placing item.
    local stack = event.stack
    local item_name = valid(stack) and stack.valid_for_read and stack.name
    local quality_name = valid(stack) and stack.valid_for_read
      and valid(stack.quality) and stack.quality.name or "normal"
    local refund_position = {x = entity.position.x, y = entity.position.y}

    entity.destroy()

    local hub = valid(platform.hub) and platform.hub
    local inventory = valid(hub) and hub.get_inventory(defines.inventory.hub_main)
    local inserted = 0
    if valid(inventory) and item_name then
      inserted = inventory.insert{
        name = item_name,
        count = 1,
        quality = quality_name
      }
    end
    if item_name and inserted < 1 then
      platform.surface.spill_item_stack{
        position = valid(hub) and hub.position or refund_position,
        stack = {name = item_name, count = 1, quality = quality_name},
        force = platform.force,
        enable_looted = true
      }
    end
    return
  end

  if node_kind(entity) then
    entity.rotatable = false
    local entry = ensure_node(entity)
    if entry then
      ensure_direction_visual(entry)
      ensure_probe_visual(entry)
    end
  end

  local intersects_reservation = false
  for _, reservation in pairs(state.reservations) do
    local reserved = reservation.surface_index == entity.surface.index
    if reserved then
      if reservation.tile_lookup then
        reserved = entity_intersects_tile_lookup(entity, reservation.tile_lookup)
      else
        reserved = entity.position.x >= reservation.area.left_top.x
          and entity.position.x < reservation.area.right_bottom.x
          and entity.position.y >= reservation.area.left_top.y
          and entity.position.y < reservation.area.right_bottom.y
      end
    end
    if reserved then
      intersects_reservation = true
      break
    end
  end

  local is_station = is_permanent_station_platform(platform)
  local needs_special_floor = is_station and not intersects_reservation
  local missing_floor = false

  if needs_special_floor then
    local box = entity.bounding_box
    local min_x = math.floor(box.left_top.x)
    local max_x = math.ceil(box.right_bottom.x) - 1
    local min_y = math.floor(box.left_top.y)
    local max_y = math.ceil(box.right_bottom.y) - 1

    for x = min_x, max_x do
      for y = min_y, max_y do
        if not is_docked_ship_tile(platform, {x = x, y = y})
          and platform.surface.get_tile(x, y).name ~= "stellar-station-foundation" then
          missing_floor = true
          break
        end
      end
      if missing_floor then break end
    end
  end

  if intersects_reservation or missing_floor then
    local stack = event.stack
    local item_name = valid(stack) and stack.valid_for_read and stack.name
    local quality_name = valid(stack) and stack.valid_for_read
      and valid(stack.quality) and stack.quality.name or "normal"
    local refund_position = entity.position

    entity.destroy()

    local hub = valid(platform.hub) and platform.hub
    local inventory = valid(hub) and hub.get_inventory(defines.inventory.hub_main)
    local inserted = 0
    if valid(inventory) and item_name then
      inserted = inventory.insert{
        name = item_name,
        count = 1,
        quality = quality_name
      }
    end
    if item_name and inserted < 1 then
      platform.surface.spill_item_stack{
        position = valid(hub) and hub.position or refund_position,
        stack = {name = item_name, count = 1, quality = quality_name},
        force = platform.force,
        enable_looted = true
      }
    end
  end
end

function M.refresh_all()
  local state = get_state()

  -- Recover old experimental handshake entries. That version hid a ship
  -- without creating a station-side copy, so do not leave those ships hidden.
  for key, legacy_docks in pairs(state) do
    if type(key) == "number" and type(legacy_docks) == "table" then
      for ship_index, dock in pairs(legacy_docks) do
        local force = game.forces[key]
        local ship = force and force.platforms[ship_index]
        if valid(ship) then
          ship.paused = dock.was_paused == true
          ship.hidden = dock.was_hidden == true
          if valid(ship.surface) then
            force.set_surface_hidden(ship.surface, dock.surface_was_hidden == true)
          end
        end
      end
      state[key] = nil
    end
  end

  scan_nodes()

  -- Rebuild the transient animation index from persistent per-node state.
  state.probes_animations_active = {}
  for unit_number, entry in pairs(state.nodes_by_unit) do
    if entry.kind == "station" and valid(entry.entity) then
      ensure_probe_visual(entry)
      if entry.probes_animation_state == "docking"
        or entry.probes_animation_state == "undocking" then
        state.probes_animations_active[unit_number] = entry
      end
    end
  end

  -- Saved reservations were calculated for the former 1x1 anchors. Rebuild
  -- every undocked station berth with the new full-size node geometry.
  for station_unit, station_entry in pairs(state.nodes_by_unit) do
    if station_entry.kind == "station"
      and valid(station_entry.entity)
      and not station_entry.docked_platform_index then
      local ship_entry = station_entry.target_id
        and resolve_node(station_entry.target_id)
        or nil

      clear_reservation(station_unit)
      station_entry.reservation = nil

      if ship_entry then
        create_reservation(station_entry.entity, ship_entry)
      end
    end
  end
end

function M.register()
  local state = get_state()
  state.docks = state.docks or {}
  -- This handler is cheap while idle: it returns immediately when the active
  -- animation set is empty, and only updates nodes during a docking transition.
  script.on_nth_tick(1, advance_probe_animations)

  local previous_cloned_handler = script.get_event_handler(defines.events.on_entity_cloned)
  script.on_event(defines.events.on_entity_cloned, function(event)
    if previous_cloned_handler then previous_cloned_handler(event) end

    local capture = active_clone_capture
    if not capture or not valid(event.source) or not valid(event.destination) then return end
    if event.source.surface ~= capture.source_surface
      or event.destination.surface ~= capture.destination_surface then return end

    capture.entities[#capture.entities + 1] = event.destination
    if event.source.unit_number then
      capture.by_source_unit[event.source.unit_number] = event.destination
    end
  end)

  local previous_built_handler = script.get_event_handler(defines.events.on_space_platform_built_entity)
  script.on_event(defines.events.on_space_platform_built_entity, function(event)
    if previous_built_handler then previous_built_handler(event) end
    handle_built_entity(event)
  end)

  script.on_event(defines.events.on_space_platform_built_tile, handle_built_tile)
  local function register_built_node(event)
    local entity = event.created_entity or event.entity
    if not valid(entity) or not node_kind(entity) then return end
    entity.rotatable = false
    local entry = ensure_node(entity)
    if entry then ensure_direction_visual(entry) end
  end

  local function chain_event(event_id, callback)
    local previous = script.get_event_handler(event_id)
    script.on_event(event_id, function(event)
      if previous then previous(event) end
      callback(event)
    end)
  end

  chain_event(defines.events.on_built_entity, function(event)
    handle_built_ghost(event)
    register_built_node(event)
  end)
  chain_event(defines.events.on_robot_built_entity, function(event)
    handle_built_ghost(event)
    register_built_node(event)
  end)
  chain_event(defines.events.on_entity_died, function() cleanup_stale_nodes() end)
  chain_event(defines.events.on_player_mined_entity, function() cleanup_stale_nodes() end)
  chain_event(defines.events.on_robot_mined_entity, function() cleanup_stale_nodes() end)
  chain_event(defines.events.script_raised_destroy, function() cleanup_stale_nodes() end)
  script.on_event(defines.events.on_marked_for_deconstruction, handle_marked_for_deconstruction)
  script.on_event(defines.events.on_pre_ghost_deconstructed, handle_pre_ghost_deconstructed)
  script.on_event(defines.events.on_player_deconstructed_area, handle_player_deconstructed_area)
  script.on_event("stellar-energy-open-docking-node", M.on_custom_input)

end

return M
