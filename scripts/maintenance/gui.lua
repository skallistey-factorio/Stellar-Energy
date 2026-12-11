local common = require("config.maintenance.common")
local manager = require("scripts.maintenance.manager")

local M = {}
local PREFIX = "stellar-maintenance-"
local FRAME_NAME = PREFIX .. "frame"
local CLOSE_NAME = PREFIX .. "close"
local CUSTOM_INPUT = "stellar-energy-open-docking-node"

local function valid(object)
  return object and object.valid
end

local function get_gui_state()
  storage.stellar_energy_maintenance_gui =
    storage.stellar_energy_maintenance_gui or {}
  return storage.stellar_energy_maintenance_gui
end

local function get_frame(player)
  if not valid(player) then return nil end
  local screen_frame = player.gui.screen[FRAME_NAME]
  if valid(screen_frame) then return screen_frame end
  local relative_frame = player.gui.relative[FRAME_NAME]
  if valid(relative_frame) then return relative_frame end
  return nil
end

local function destroy(player)
  if not valid(player) then return end
  local screen_frame = player.gui.screen[FRAME_NAME]
  if valid(screen_frame) then screen_frame.destroy() end
  local relative_frame = player.gui.relative[FRAME_NAME]
  if valid(relative_frame) then relative_frame.destroy() end
  get_gui_state()[player.index] = nil
end

local function get_part(record, part_id)
  if not record then return nil end
  for _, part in ipairs(record.constructions) do
    if part.id == part_id then return part end
  end
  return nil
end

local function update_part_widgets(frame, part)
  local slot = frame[PREFIX .. "slot-" .. part.id]
  local progress = frame[PREFIX .. "condition-" .. part.id]
  local wear_label = frame[PREFIX .. "wear-" .. part.id]

  if valid(slot) then
    slot.sprite = "item/" .. part.kit
    slot.number = part.stock > 0 and part.stock or nil
    slot.tooltip = {
      "", game.item_prototypes[part.kit].localised_name,
      "\\n", "ЛКМ: добавить комплект с курсора или забрать комплект в курсор"
    }
  end
  if valid(progress) then
    progress.value = math.max(0, math.min(1, 1 - part.wear / 100))
  end
  if valid(wear_label) then
    wear_label.caption = string.format("%d%% износ", math.floor(part.wear))
  end
end

local function refresh(player, entity)
  if not (valid(player) and valid(entity)) then return false end
  local record = manager.get_record(entity)
  local frame = get_frame(player)
  if not (record and valid(frame)) then return false end

  for _, part in ipairs(record.constructions) do
    update_part_widgets(frame, part)
  end

  local efficiency = frame[PREFIX .. "efficiency"]
  if valid(efficiency) then
    efficiency.caption = "Общая эффективность: "
      .. math.floor((record.performance or 1) * 100) .. "%"
  end
  return true
end

local function add_construction_row(frame, part)
  local section = frame.add{
    type = "flow",
    direction = "vertical"
  }
  section.style.vertical_spacing = 3

  local title = section.add{
    type = "label",
    caption = part.name
  }
  title.style.font = "default-bold"

  local row = section.add{
    type = "flow",
    direction = "horizontal"
  }
  row.style.vertical_align = "center"

  local slot = row.add{
    type = "sprite-button",
    name = PREFIX .. "slot-" .. part.id,
    sprite = "item/" .. part.kit,
    style = "slot_button",
    tags = {maintenance_part_id = part.id},
    tooltip = game.item_prototypes[part.kit].localised_name
  }
  slot.number = part.stock > 0 and part.stock or nil

  local progress = row.add{
    type = "progressbar",
    name = PREFIX .. "condition-" .. part.id,
    value = math.max(0, 1 - part.wear / 100)
  }
  progress.style.width = 205
  progress.style.height = 18

  local wear = row.add{
    type = "label",
    name = PREFIX .. "wear-" .. part.id,
    caption = string.format("%d%% износ", math.floor(part.wear))
  }
  wear.style.width = 76

  section.add{type = "line"}
end

function M.open(player, entity)
  if not (valid(player) and valid(entity)) then return false end
  local record = manager.get_record(entity)
  local config = manager.get_config(entity.name)
  if not (record and config) then return false end

  local old = get_frame(player)
  if valid(old) then old.destroy() end

  local anchor_gui
  if entity.name == "stellar-plasma-converter" then
    anchor_gui = defines.relative_gui_type.assembling_machine_gui
  elseif entity.name == "stellar-starlight-processor"
      or entity.name == "stellar-concentrated-starlight-receiver"
      or entity.name == "stellar-orbit-starlight-transmitter"
      or entity.name == "stellar-planet-starlight-receiver" then
    -- Storage-tank windows use the pipe GUI anchor in Factorio 2.1.
    anchor_gui = defines.relative_gui_type.pipe_gui
  end

  local frame
  if anchor_gui then
    frame = player.gui.relative.add{
      type = "frame",
      name = FRAME_NAME,
      direction = "vertical",
      caption = {"", "Обслуживание: ", entity.localised_name},
      anchor = {
        gui = anchor_gui,
        position = defines.relative_gui_position.right
      }
    }
  else
    frame = player.gui.screen.add{
      type = "frame",
      name = FRAME_NAME,
      direction = "vertical",
      caption = {"", "Обслуживание: ", entity.localised_name}
    }
    frame.auto_center = false
    -- Docking settings and other custom windows remain untouched.
    -- This maintenance window is a separate panel at the upper-left.
    frame.location = {x = 20, y = 20}
  end
  frame.style.width = 420

  frame.add{
    type = "label",
    caption = "Состояние конструкций и ремонтные комплекты"
  }

  for _, part in ipairs(record.constructions) do
    add_construction_row(frame, part)
  end

  frame.add{
    type = "label",
    name = PREFIX .. "efficiency",
    caption = "Общая эффективность: "
      .. math.floor((record.performance or 1) * 100) .. "%"
  }
  frame.add{
    type = "button",
    name = CLOSE_NAME,
    caption = "Закрыть"
  }

  get_gui_state()[player.index] = {entity = entity}
  return true
end

local function cursor_over_entity(entity, position)
  if not (valid(entity) and position) then return false end
  local ok, box = pcall(function() return entity.bounding_box end)
  if not ok or not box then return false end
  return position.x >= box.left_top.x
    and position.x <= box.right_bottom.x
    and position.y >= box.left_top.y
    and position.y <= box.right_bottom.y
end

local function find_clicked_entity(player, event)
  local position = event.cursor_position
  if not position then return nil end

  local selected = player.selected
  if valid(selected) and manager.get_config(selected.name)
      and cursor_over_entity(selected, position) then
    return selected
  end

  if not valid(player.surface) then return nil end
  local found = player.surface.find_entities_filtered{
    area = {
      {x = position.x - 0.25, y = position.y - 0.25},
      {x = position.x + 0.25, y = position.y + 0.25}
    },
    name = manager.get_config_names()
  }
  for _, entity in pairs(found or {}) do
    if valid(entity) and manager.get_config(entity.name)
        and cursor_over_entity(entity, position) then
      return entity
    end
  end
  return nil
end

local function transfer_from_cursor(player, entity, part)
  local record = manager.get_record(entity)
  local cursor = player.cursor_stack
  if not (record and valid(record.store) and cursor and cursor.valid) then return end
  local inv = record.store.get_inventory(defines.inventory.chest)
  if not (inv and inv.valid) then return end

  if cursor.valid_for_read then
    -- Only the exact repair kit for the clicked construction is accepted.
    if cursor.name ~= part.kit then return end
    local inserted = inv.insert{
      name = cursor.name,
      count = cursor.count,
      quality = cursor.quality and cursor.quality.name or "normal"
    }
    if inserted > 0 then cursor.count = cursor.count - inserted end
    return
  end

  -- With an empty cursor, clicking the cell takes that construction's kit.
  local stored = inv.find_item_stack(part.kit)
  if not (stored and stored.valid_for_read) then return end
  local prototype = game.item_prototypes[part.kit]
  local count = math.min(stored.count, prototype.stack_size)
  local quality_name = stored.quality and stored.quality.name or "normal"
  cursor.set_stack{name = part.kit, count = count, quality = quality_name}
  stored.count = stored.count - count
end

local function chain_event(event_id, callback)
  if not event_id then return end
  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end

function M.register()
  get_gui_state()

  -- Existing native and mod-specific entity windows are not replaced.
  chain_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    local entity = event.entity
    if valid(player) and valid(entity) and manager.get_config(entity.name) then
      M.open(player, entity)
    end
  end)

  chain_event(defines.events.on_gui_click, function(event)
    local player = game.get_player(event.player_index)
    local element = event.element
    if not (valid(player) and valid(element)) then return end

    if element.name == CLOSE_NAME then
      destroy(player)
      return
    end

    local tags = element.tags
    local part_id = tags and tags.maintenance_part_id
    if not part_id then return end

    local state = get_gui_state()[player.index]
    local entity = state and state.entity
    local record = valid(entity) and manager.get_record(entity) or nil
    local part = get_part(record, part_id)
    if not part then return end

    transfer_from_cursor(player, entity, part)
    if record.store and record.store.valid then
      local inv = record.store.get_inventory(defines.inventory.chest)
      if inv and inv.valid then part.stock = inv.get_item_count(part.kit) end
    end
    refresh(player, entity)
  end)

  -- Docking's own input handler opens its settings GUI first. Do not gate
  -- maintenance on player.opened: both windows are intentionally independent.
  chain_event(CUSTOM_INPUT, function(event)
    local player = game.get_player(event.player_index)
    if not valid(player) or event.in_gui then return end
    local entity = find_clicked_entity(player, event)
    if entity then M.open(player, entity) end
  end)

  script.on_nth_tick(common.gui_refresh_ticks, function()
    for player_index, state in pairs(get_gui_state()) do
      local player = game.get_player(player_index)
      local entity = state and state.entity
      if not (valid(player) and valid(entity)
          and refresh(player, entity)) then
        if valid(player) then destroy(player) end
        get_gui_state()[player_index] = nil
      end
    end
  end)
end

return M
