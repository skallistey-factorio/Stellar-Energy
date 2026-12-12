local manager = require("scripts.maintenance.manager")

local M = {}
local PREFIX = "stellar-maintenance-burn-"
local FRAME_NAME = PREFIX .. "frame"
local CLOSE_NAME = PREFIX .. "close"
local CUSTOM_INPUT = "stellar-energy-open-docking-node"

local function enabled()
  local setting = settings.global["stellar-energy-maintenance-enabled"]
  return not setting or setting.value
end

local function valid(object)
  return object and object.valid
end

local function gui_state()
  storage.stellar_energy_maintenance_burn_gui =
    storage.stellar_energy_maintenance_burn_gui or {}
  return storage.stellar_energy_maintenance_burn_gui
end

local function set_caption_if_changed(element, caption)
  if valid(element) and element.caption ~= caption then
    element.caption = caption
  end
end

local function get_frame(player)
  if not valid(player) then return nil end
  local frame = player.gui.screen[FRAME_NAME]
  return valid(frame) and frame or nil
end

local function destroy(player)
  if not valid(player) then return end

  local frame = player.gui.screen[FRAME_NAME]
  if valid(frame) then frame.destroy() end

  gui_state()[player.index] = nil
end

local function add_inventory(frame, record)
  local store = record.store
  if not valid(store) then return false end

  local inventory = store.get_inventory(defines.inventory.chest)
  if not (inventory and inventory.valid) then return false end

  local heading = frame.add{
    type = "label",
    caption = "Ремкомплекты — отдельная ячейка для каждой конструкции"
  }
  heading.style.font = "default-bold"

  local inventory_element = frame.add{
    type = "inventory",
    name = PREFIX .. "inventory"
  }
  inventory_element.inventory = inventory
  inventory_element.slots_per_row = #record.constructions
  inventory_element.handle_cursor_transfer = true
  inventory_element.handle_cursor_split = true
  inventory_element.handle_open_item = false
  inventory_element.handle_open_mod_item = false
  inventory_element.handle_send_stack_to_trash = false
  inventory_element.handle_send_stacks_to_trash = false

  local width = 50 * #record.constructions
  inventory_element.style.minimal_width = width
  inventory_element.style.maximal_width = width
  inventory_element.style.minimal_height = 56
  inventory_element.style.maximal_height = 56
  inventory_element.style.vertically_stretchable = false

  return true
end

local function add_burner_row(frame, part)
  local row = frame.add{
    type = "flow",
    name = PREFIX .. "row-" .. part.id,
    direction = "horizontal"
  }
  row.style.vertical_align = "center"
  row.style.horizontal_spacing = 8
  row.style.minimal_width = 600

  local icon = row.add{
    type = "sprite",
    sprite = "item/" .. part.kit
  }
  icon.style.width = 32
  icon.style.height = 32

  local title = row.add{
    type = "label",
    caption = part.name
  }
  title.style.width = 180
  title.style.font = "default"

  -- Use Factorio's own burning progress-bar skin. Its value is read from
  -- this construction's real LuaBurner, not from an independent timer.
  local bar = row.add{
    type = "progressbar",
    name = PREFIX .. "bar-" .. part.id,
    style = "burning_progressbar",
    value = 0
  }
  bar.style.width = 220
  bar.style.height = 18

  local status = row.add{
    type = "label",
    name = PREFIX .. "status-" .. part.id,
    caption = "Нет активного ремонта"
  }
  status.style.width = 130

  return row
end

local function refresh(player, state)
  if not (valid(player) and state and valid(state.entity)
      and state.record and valid(get_frame(player))) then
    return false
  end

  local frame = get_frame(player)

  for _, part in ipairs(state.record.constructions or {}) do
    local bar = frame[PREFIX .. "row-" .. part.id]
        and frame[PREFIX .. "row-" .. part.id][PREFIX .. "bar-" .. part.id]
    local status_element = frame[PREFIX .. "row-" .. part.id]
        and frame[PREFIX .. "row-" .. part.id][PREFIX .. "status-" .. part.id]

    local progress, status = manager.get_burner_state(part)

    if valid(bar) and math.abs(bar.value - progress) > 0.001 then
      bar.value = progress
    end

    local caption
    if status == "burning" then
      caption = string.format(
        "Горение: %d%%",
        math.floor(progress * 100 + 0.5)
      )
    elseif status == "starting" then
      caption = "Запуск горелки"
    elseif status == "finishing" then
      caption = "Завершение"
    else
      caption = "Ожидание ремонта"
    end

    set_caption_if_changed(status_element, caption)
  end

  return true
end

function M.open(player, entity)
  if not enabled() then return false end
  if not (valid(player) and valid(entity)) then return false end

  local record = manager.get_record(entity)
  if not (record and manager.get_config(entity.name)) then return false end

  -- Start a waiting repair immediately when the panel is opened.
  manager.check_repairs(entity)
  destroy(player)

  local frame = player.gui.screen.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "vertical",
    caption = {"", "Обслуживание: ", entity.localised_name}
  }
  frame.style.width = 640
  frame.auto_center = false
  frame.location = {x = 20, y = 20}

  frame.add{
    type = "label",
    caption = "Ремонт выполняется реальным сгоранием ремкомплектов"
  }

  if not add_inventory(frame, record) then
    frame.destroy()
    return false
  end

  frame.add{type = "line"}

  for _, part in ipairs(record.constructions) do
    add_burner_row(frame, part)
  end

  frame.add{type = "line"}
  frame.add{
    type = "button",
    name = CLOSE_NAME,
    caption = "Закрыть"
  }

  local state = {entity = entity, record = record}
  gui_state()[player.index] = state
  refresh(player, state)
  return true
end

local function cursor_over_entity(entity, position)
  if not (valid(entity) and position) then return false end
  local box = entity.bounding_box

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
  gui_state()

  chain_event(defines.events.on_gui_opened, function(event)
    if not enabled() then return end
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
    if not enabled() then return end
    local player = game.get_player(event.player_index)
    if not valid(player) or event.in_gui then return end

    local entity = find_clicked_entity(player, event)
    if entity then M.open(player, entity) end
  end)
end

-- Only players with this compact panel open are updated. The burn itself is
-- simulated continuously by Factorio; Lua only samples its native state.
function M.on_fast_tick()
  if not enabled() then return end
  local states = gui_state()

  for player_index, state in pairs(states) do
    local player = game.get_player(player_index)

    if not (valid(player) and refresh(player, state)) then
      if valid(player) then destroy(player) end
      states[player_index] = nil
    end
  end
end

function M.set_enabled(value)
  if value then return end
  local states = gui_state()
  for player_index in pairs(states) do
    local player = game.get_player(player_index)
    if valid(player) then destroy(player) end
    states[player_index] = nil
  end
end

return M
