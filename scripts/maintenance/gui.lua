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

local function set_caption_if_changed(element, value)
  if valid(element) and element.caption ~= value then
    element.caption = value
  end
end

local function update_part_widgets(frame, record, part, now)
  -- GUI elements are nested inside each construction section. Resolve each
  -- element from its actual parent instead of looking it up on the frame.
  local section = frame[PREFIX .. "construction-" .. part.id]
  local condition_row = valid(section)
      and section[PREFIX .. "condition-row-" .. part.id]
  local repair_row = valid(section)
      and section[PREFIX .. "repair-row-" .. part.id]

  local condition = valid(condition_row)
      and condition_row[PREFIX .. "condition-" .. part.id]
  local wear_label = valid(condition_row)
      and condition_row[PREFIX .. "wear-" .. part.id]
  local repair = valid(repair_row)
      and repair_row[PREFIX .. "repair-" .. part.id]
  local repair_percent = valid(repair_row)
      and repair_row[PREFIX .. "repair-percent-" .. part.id]

  local wear = manager.get_display_wear(record, part, now)
  local condition_value = math.max(0, math.min(1, 1 - wear / 100))

  -- Wear accumulates very slowly (1% per working hour). Avoid writing
  -- this bar on tiny changes; 0.0001 keeps the display sufficiently precise
  -- while reducing GUI invalidations by roughly 10x.
  if valid(condition)
      and math.abs(condition.value - condition_value) > 0.0001 then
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
    progress_caption = string.format(
      "Выполняется: %d%%",
      math.floor(progress * 100 + 0.5)
    )
  elseif wear >= common.repair_step_percent then
    progress_caption = "Ожидание ремонта"
  else
    progress_caption = "Не требуется"
  end

  set_caption_if_changed(repair_percent, progress_caption)
end

local function refresh(player, entity)
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  local frame = get_frame(player)
  if not (record and valid(frame)) then return false end

  local now = game.tick
  for _, part in ipairs(record.constructions) do
    update_part_widgets(frame, record, part, now)
  end

  local efficiency = frame[PREFIX .. "efficiency"]
  local efficiency_caption = "Общая эффективность: "
    .. math.floor((record.performance or 1) * 100) .. "%"
  set_caption_if_changed(efficiency, efficiency_caption)

  return true
end

local function add_repair_inventory(frame, record)
  local inventory
  if valid(record.store) then
    inventory = record.store.get_inventory(defines.inventory.chest)
  end

  if not (inventory and inventory.valid) then
    return false
  end

  local heading = frame.add{
    type = "label",
    caption = "Ремкомплекты — по одному типу в каждой ячейке"
  }
  heading.style.font = "default-bold"

  -- This is the same native inventory widget used by the reactor fuel panel:
  -- the game itself draws item icons/counts and handles cursor transfers.
  -- Inventory filters ensure that each of the six slots accepts only its kit.
  local inventory_element = frame.add{
    type = "inventory",
    name = PREFIX .. "kit-inventory"
  }
  inventory_element.inventory = inventory
  inventory_element.slots_per_row = #record.constructions

  -- Keep the six native slots completely visible in one row. The widget
  -- owns stack counts and cursor transfers; no Lua polling is needed.
  inventory_element.handle_cursor_transfer = true
  inventory_element.handle_cursor_split = true
  inventory_element.handle_open_item = false
  inventory_element.handle_open_mod_item = false
  inventory_element.handle_send_stack_to_trash = false
  inventory_element.handle_send_stacks_to_trash = false

  local slot_width = 50 * #record.constructions
  inventory_element.style.minimal_width = slot_width
  inventory_element.style.maximal_width = slot_width
  inventory_element.style.minimal_height = 56
  inventory_element.style.maximal_height = 56
  inventory_element.style.vertically_stretchable = false

  return true
end

local function add_construction_row(frame, part)
  local section = frame.add{
    type = "flow",
    name = PREFIX .. "construction-" .. part.id,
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
    name = PREFIX .. "condition-row-" .. part.id,
    direction = "horizontal"
  }
  condition_row.style.vertical_align = "center"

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
    name = PREFIX .. "repair-row-" .. part.id,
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
  repair_percent.style.width = 112

  section.add{type = "line"}
end

function M.open(player, entity)
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  local config = manager.get_config(entity.name)
  if not (record and config) then return false end

  -- Start immediately when this building already has enough wear and kits.
  manager.check_repairs(entity)

  destroy(player)

  local frame = player.gui.screen.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "vertical",
    caption = {"", "Обслуживание: ", entity.localised_name}
  }
  frame.style.width = 500
  frame.auto_center = false
  frame.location = {x = 20, y = 20}

  frame.add{
    type = "label",
    caption = "Состояние конструкций и обслуживание"
  }

  if not add_repair_inventory(frame, record) then
    frame.destroy()
    return false
  end

  frame.add{type = "line"}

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

    if valid(player) and valid(element) and element.name == CLOSE_NAME then
      destroy(player)
    end
  end)

  chain_event(CUSTOM_INPUT, function(event)
    local player = game.get_player(event.player_index)
    if not valid(player) or event.in_gui then return end

    local entity = find_clicked_entity(player, event)
    if entity then M.open(player, entity) end
  end)
end

-- The inventory widget updates itself inside the Factorio GUI. This function
-- now updates only wear/repair bars, and only for panels currently on screen.
function M.on_fast_tick()
  local gui_state = get_gui_state()

  for player_index, state in pairs(gui_state) do
    local player = game.get_player(player_index)
    local entity = state and state.entity

    -- Repair scheduling is already handled by the manager's global
    -- 50-tick building scan. Do not rescan the inventory from every open
    -- maintenance panel on each GUI refresh.

    if not (valid(player) and valid(entity)
        and refresh(player, entity)) then
      if valid(player) then destroy(player) end
      gui_state[player_index] = nil
    end
  end
end

return M
