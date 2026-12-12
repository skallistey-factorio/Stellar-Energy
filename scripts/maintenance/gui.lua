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

  local frame = player.gui.screen[FRAME_NAME]
  if valid(frame) then return frame end

  frame = player.gui.relative[FRAME_NAME]
  if valid(frame) then return frame end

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

local function read_part_stock(inv, part)
  if not (inv and inv.valid) then return 0 end

  local first = part.inventory_slot_start or 1
  local count = part.inventory_slot_count or #inv
  local last = math.min(#inv, first + count - 1)
  local total = 0

  for slot_index = first, last do
    local stack = inv[slot_index]
    if stack.valid_for_read and stack.name == part.kit then
      total = total + stack.count
    end
  end

  return total
end

local function set_number_if_changed(element, value)
  if valid(element) and element.number ~= value then
    element.number = value
  end
end

local function set_caption_if_changed(element, value)
  if valid(element) and element.caption ~= value then
    element.caption = value
  end
end

local function update_part_widgets(frame, record, inv, part, now)
  local slot = frame[PREFIX .. "slot-" .. part.id]
  local condition = frame[PREFIX .. "condition-" .. part.id]
  local wear_label = frame[PREFIX .. "wear-" .. part.id]
  local repair = frame[PREFIX .. "repair-" .. part.id]
  local repair_percent = frame[PREFIX .. "repair-percent-" .. part.id]

  -- Read only this building's six-slot group. No world-wide inventory scan.
  local stock = read_part_stock(inv, part)
  part.stock = stock
  set_number_if_changed(slot, stock > 0 and stock or nil)

  local wear = manager.get_display_wear(record, part, now)
  local condition_value = math.max(0, math.min(1, 1 - wear / 100))

  if valid(condition) and math.abs(condition.value - condition_value) > 0.00001 then
    condition.value = condition_value
  end

  set_caption_if_changed(
    wear_label,
    string.format("%d%% износ", math.floor(wear))
  )

  local progress = manager.get_repair_progress(part, now)
  if valid(repair) and math.abs(repair.value - progress) > 0.00001 then
    repair.value = progress
  end

  local progress_caption
  if part.repair_in_progress then
    progress_caption = string.format("%d%%", math.floor(progress * 100))
  elseif wear >= common.repair_step_percent then
    progress_caption = "Ожидание"
  else
    progress_caption = "—"
  end

  set_caption_if_changed(repair_percent, progress_caption)
end

local function refresh(player, entity)
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  local frame = get_frame(player)
  if not (record and valid(frame)) then return false end

  local inv
  if valid(record.store) then
    inv = record.store.get_inventory(defines.inventory.chest)
  end

  if not (inv and inv.valid) then return false end

  local now = game.tick
  for _, part in ipairs(record.constructions) do
    update_part_widgets(frame, record, inv, part, now)
  end

  local efficiency = frame[PREFIX .. "efficiency"]
  local efficiency_caption = "Общая эффективность: "
    .. math.floor((record.performance or 1) * 100) .. "%"
  set_caption_if_changed(efficiency, efficiency_caption)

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
    tooltip = {
      "",
      prototypes.item[part.kit].localised_name,
      "\n",
      "ЛКМ: добавить комплект с курсора или забрать комплект в курсор"
    }
  }
  slot.number = part.stock > 0 and part.stock or nil

  local condition = condition_row.add{
    type = "progressbar",
    name = PREFIX .. "condition-" .. part.id,
    value = math.max(0, 1 - (part.wear or 0) / 100)
  }
  condition.style.width = 205
  condition.style.height = 18
  condition.style.color = {r = 0.20, g = 0.78, b = 0.34}

  local wear = condition_row.add{
    type = "label",
    name = PREFIX .. "wear-" .. part.id,
    caption = string.format("%d%% износ", math.floor(part.wear or 0))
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
    value = 0
  }
  repair.style.width = 255
  repair.style.height = 12
  repair.style.color = {r = 0.18, g = 0.62, b = 1.0}

  local repair_percent = repair_row.add{
    type = "label",
    name = PREFIX .. "repair-percent-" .. part.id,
    caption = "—"
  }
  repair_percent.style.width = 62

  section.add{type = "line"}
end

function M.open(player, entity)
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  local config = manager.get_config(entity.name)
  if not (record and config) then return false end

  -- The maintenance panel stays independent of the building's native GUI.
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
  refresh(player, entity)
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

local function find_part_stack(inv, part)
  local first = part.inventory_slot_start or 1
  local last = first + (part.inventory_slot_count or #inv) - 1

  for slot_index = first, math.min(last, #inv) do
    local stack = inv[slot_index]
    if stack.valid_for_read and stack.name == part.kit then
      return stack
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
    -- Inventory filters reject every item except the kit assigned to its
    -- dedicated slot group. Keep the GUI-side exact-name check as well.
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

  local stored = find_part_stack(inv, part)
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
    refresh(player, entity)
  end)

  chain_event(CUSTOM_INPUT, function(event)
    local player = game.get_player(event.player_index)
    if not valid(player) or event.in_gui then return end

    local entity = find_clicked_entity(player, event)
    if entity then M.open(player, entity) end
  end)
end

-- Called by the single maintenance fast-tick scheduler. It only visits open
-- maintenance panels; closed buildings and their inventories are not scanned.
function M.on_fast_tick()
  local gui_state = get_gui_state()

  for player_index, state in pairs(gui_state) do
    local player = game.get_player(player_index)
    local entity = state and state.entity

    if not (valid(player) and valid(entity)
        and refresh(player, entity)) then
      if valid(player) then destroy(player) end
      gui_state[player_index] = nil
    end
  end
end

return M
