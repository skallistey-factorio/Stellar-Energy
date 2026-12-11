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

local function refresh(player, entity)
  if not (valid(player) and valid(entity)) then return false end
  local record = manager.get_record(entity)
  local frame = get_frame(player)
  if not (record and valid(frame)) then return false end

  for _, part in ipairs(record.constructions) do
    local wear_label = frame[PREFIX .. "wear-" .. part.id]
    local stock_label = frame[PREFIX .. "stock-" .. part.id]
    if valid(wear_label) then
      wear_label.caption = part.name .. " — износ: " .. math.floor(part.wear) .. "%"
    end
    if valid(stock_label) then
      stock_label.caption = "Комплектов: " .. part.stock
    end
  end

  local efficiency = frame[PREFIX .. "efficiency"]
  if valid(efficiency) then
    efficiency.caption = "Общая эффективность: "
      .. math.floor((record.performance or 1) * 100) .. "%"
  end
  return true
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
    -- In Factorio 2.1 storage-tank controls use the pipe GUI anchor.
    anchor_gui = defines.relative_gui_type.pipe_gui
  end

  local frame
  if anchor_gui then
    -- Place maintenance beside the native entity window, never over it.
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
    -- Custom Stellar Energy windows remain centered; this separate panel
    -- stays at the side. The receiver's old information panel is also kept
    -- intact at the top-left, so it is not used as an anchor.
    frame.location = {x = 20, y = 20}
  end
  frame.style.width = 390

  frame.add{
    type = "label",
    caption = "Состояние конструкций и ремонтные запасы"
  }

  for _, part in ipairs(record.constructions) do
    local row = frame.add{
      type = "flow",
      direction = "horizontal"
    }
    local wear = row.add{
      type = "label",
      name = PREFIX .. "wear-" .. part.id,
      caption = part.name .. " — износ: " .. math.floor(part.wear) .. "%"
    }
    wear.style.horizontally_stretchable = true
    row.add{
      type = "label",
      name = PREFIX .. "stock-" .. part.id,
      caption = "Комплектов: " .. part.stock
    }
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

  -- Fallback for the first click before the selection cache has updated.
  if not valid(player.surface) then return nil end
  local names = manager.get_config_names()
  local found = player.surface.find_entities_filtered{
    area = {
      {x = position.x - 0.25, y = position.y - 0.25},
      {x = position.x + 0.25, y = position.y + 0.25}
    },
    name = names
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

  -- Entity GUIs stay untouched. This only adds a separate screen panel.
  chain_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    local entity = event.entity
    if valid(player) and valid(entity) and manager.get_config(entity.name) then
      M.open(player, entity)
    end
  end)

  chain_event(defines.events.on_gui_click, function(event)
    local element = event.element
    if not (valid(element) and element.name == CLOSE_NAME) then return end
    destroy(game.get_player(event.player_index))
  end)

  -- Reuse the existing world-click input registered by the docking system.
  -- It also opens maintenance for buildings that have no native GUI at all.
  chain_event(CUSTOM_INPUT, function(event)
    local player = game.get_player(event.player_index)
    if not valid(player) or player.opened or event.in_gui then return end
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
