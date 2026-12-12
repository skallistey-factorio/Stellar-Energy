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
  local condition = frame[PREFIX .. "condition-" .. part.id]
  local wear_label = frame[PREFIX .. "wear-" .. part.id]
  local repair = frame[PREFIX .. "repair-" .. part.id]
  local repair_percent = frame[PREFIX .. "repair-percent-" .. part.id]

  if valid(slot) then
    slot.sprite = "item/" .. part.kit
    slot.number = part.stock > 0 and part.stock or nil
    slot.tooltip = {
      "",
      prototypes.item[part.kit].localised_name,
      "\n",
      "ЛКМ: добавить комплект с курсора или забрать комплект в курсор"
    }
  end

  if valid(condition) then
    condition.value = math.max(0, math.min(1, 1 - part.wear / 100))
  end

  if valid(wear_label) then
    wear_label.caption = string.format("%d%% износ", math.floor(part.wear))
  end

  if valid(repair) then
    repair.value = part.repair_in_progress
      and math.max(0, math.min(1, part.repair_progress or 0))
      or 0
  end

  if valid(repair_percent) then
    if part.repair_in_progress then
      repair_percent.caption = string.format(
        "%d%%",
        math.floor((part.repair_progress or 0) * 100)
      )
    elseif part.wear >= common.repair_step_percent then
      repair_percent.caption = "Ожидание"
    else
      repair_percent.caption = "—"
    end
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

  local condition_row = section.add{
    type = "flow",
    direction = "horizontal"
  }
  condition_row.style.vertical_align = "center"

  local slot = condition_row.add{
    type = "sprite-button",
    name = PREFIX .. "slot-" .. part.id,
    sprite = "item/" .. part.kit,
    style = "slot_button",
    tags = {maintenance_part_id = part.id},
    tooltip = prototypes.item[part.kit].localised_name
  }
  slot.number = part.stock > 0 and part.stock or nil

  local condition = condition_row.add{
    type = "progressbar",
    name = PREFIX .. "condition-" .. part.id,
    value = math.max(0, 1 - part.wear / 100)
  }
  condition.style.width = 205
  condition.style.height = 18
  condition.style.color = {r = 0.20, g = 0.78, b = 0.34}

  local wear = condition_row.add{
    type = "label",
    name = PREFIX .. "wear-" .. part.id,
    caption = string.format("%d%% износ", math.floor(part.wear))
  }
  wear.style.width = 76

  local repair_row = section.add{
    type = "flow",
    direction = "horizontal"
  }
  repair_row.style.vertical_align = "center"

  local repair_title = repair_row.add{
    type = "label",
    caption = "Ремонт"
  }
  repair_title.style.width = 48

  local repair = repair_row.add{
    type = "progressbar",
    name = PREFIX .. "repair-" .. part.id,
    value = part.repair_in_progress and (part.repair_progress or 0) or 0
  }
  repair.style.width = 255
  repair.style.height = 12
  repair.style.color = {r = 0.18, g = 0.62, b = 1.0}

  local repair_percent = repair_row.add{
    type = "label",
    name = PREFIX .. "repair-percent-" .. part.id,
    caption = part.repair_in_progress
      and string.format("%d%%", math.floor((part.repair_progress or 0) * 100))
      or "—"
  }
  repair_percent.style.width = 62

  section.add{type = "line"}
end

function M.open(player, entity)
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  local config = manager.get_config(entity.name)
  if not (record and config) then return false end

  -- Maintenance is a standalone screen panel, not attached to the machine's
  -- native GUI. Closing the native window therefore does not hide this panel.
  destroy(player)

  local frame = player.gui.screen.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "vertical",
    caption = {"", "Обслуживание: ", entity.localised_name}
  }
  frame.style.width = 440
  frame.auto_center = false
  frame.location = {x = 20, y = 20}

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

  local ok, box = pcall(function()
    return entity.bounding_box
  end)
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

  if not (
    record
    and valid(record.store)
    and cursor
    and cursor.valid
  ) then
    return
  end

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

    if inserted > 0 then
      cursor.count = cursor.count - inserted
    end
    return
  end

  -- With an empty cursor, clicking the cell takes that construction's kit.
  local stored = inv.find_item_stack(part.kit)
  if not (stored and stored.valid_for_read) then return end

  local prototype = prototypes.item[part.kit]
  local count = math.min(stored.count, prototype.stack_size)
  local quality_name = stored.quality and stored.quality.name or "normal"

  cursor.set_stack{
    name = part.kit,
    count = count,
    quality = quality_name
  }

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

    local gui_state = get_gui_state()[player.index]
    local entity = gui_state and gui_state.entity
    local record = valid(entity) and manager.get_record(entity) or nil
    local part = get_part(record, part_id)

    if not part then return end

    transfer_from_cursor(player, entity, part)

    if record.store and record.store.valid then
      local inv = record.store.get_inventory(defines.inventory.chest)
      if inv and inv.valid then
        part.stock = inv.get_item_count(part.kit)
      end
    end

    refresh(player, entity)
  end)

  -- Docking owns the same custom input. Its handler runs first; maintenance
  -- opens a separate screen panel without replacing the docking window.
  chain_event(CUSTOM_INPUT, function(event)
    local player = game.get_player(event.player_index)
    if not valid(player) or event.in_gui then return end

    local entity = find_clicked_entity(player, event)
    if entity then M.open(player, entity) end
  end)

  script.on_nth_tick(common.gui_refresh_ticks, function()
    for player_index, gui_state in pairs(get_gui_state()) do
      local player = game.get_player(player_index)
      local entity = gui_state and gui_state.entity

      if not (valid(player) and valid(entity)
          and refresh(player, entity)) then
        if valid(player) then destroy(player) end
        get_gui_state()[player_index] = nil
      end
    end
  end)
end

return M
