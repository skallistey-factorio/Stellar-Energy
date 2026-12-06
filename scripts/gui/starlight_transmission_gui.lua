local transmission = require("scripts.stellar.starlight_transmission")
local M = {}

local FRAME = "se_starlight_transmitter_frame"
local DROPDOWN = "se_starlight_transmitter_receiver_dropdown"
local APPLY = "se_starlight_transmitter_apply"
local CLOSE = "se_starlight_transmitter_close"
local RECEIVER_FRAME = "se_starlight_receiver_info_frame"
local RECEIVER_CLOSE = "se_starlight_receiver_info_close"
local RECEIVER_TRANSMITTER_LABEL = "se_starlight_receiver_transmitter_id"

local function destroy_receiver_info(player)
  local frame = player.gui.screen[RECEIVER_FRAME]
  if frame and frame.valid then frame.destroy() end
  if storage.stellar_energy_receiver_gui then
    storage.stellar_energy_receiver_gui[player.index] = nil
  end
end

local function draw_receiver_info(player, receiver)
  destroy_receiver_info(player)
  local frame = player.gui.screen.add{
    type = "frame",
    name = RECEIVER_FRAME,
    direction = "vertical",
    caption = {"stellar-energy.receiver-gui-title"}
  }
  frame.location = {x = 20, y = 20}
  frame.add{
    type = "label",
    caption = {"stellar-energy.receiver-gui-id", receiver.unit_number}
  }
  local transmitter_id = transmission.get_linked_transmitter_id(receiver.unit_number)
  frame.add{
    type = "label",
    name = RECEIVER_TRANSMITTER_LABEL,
    caption = {"stellar-energy.receiver-linked-transmitter",
      transmitter_id and tostring(transmitter_id)
        or {"stellar-energy.receiver-not-connected"}}
  }
  storage.stellar_energy_receiver_gui = storage.stellar_energy_receiver_gui or {}
  storage.stellar_energy_receiver_gui[player.index] = receiver
  frame.add{
    type = "button",
    name = RECEIVER_CLOSE,
    caption = {"stellar-energy.receiver-gui-close"}
  }
end

local function destroy(player)
  local frame = player.gui.screen[FRAME]
  if frame and frame.valid then frame.destroy() end
end

local function draw(player, transmitter)
  destroy(player)
  destroy_receiver_info(player)
  local frame = player.gui.screen.add{
    type = "frame",
    name = FRAME,
    direction = "vertical",
    caption = {"stellar-energy.transmitter-gui-title"}
  }
  frame.auto_center = true
  frame.add{
    type = "label",
    caption = {"stellar-energy.transmitter-gui-id", transmitter.unit_number}
  }
  local candidates = transmission.get_receivers(transmitter.force)
  local items = {}
  for _, candidate in ipairs(candidates) do
    items[#items + 1] = {"", candidate.platform_name, " — ",
      {"stellar-energy.transmitter-gui-location", candidate.location_name},
      " — ID: ", tostring(candidate.unit_number)}
  end
  if #items == 0 then items[1] = {"stellar-energy.transmitter-gui-no-receivers"} end
  local row = frame.add{type = "flow", direction = "horizontal"}
  row.add{type = "label", caption = {"stellar-energy.transmitter-gui-select"}}
  row.add{type = "drop-down", name = DROPDOWN, items = items, selected_index = 1}
  local linked_receiver_id = transmission.get_linked_receiver_id(transmitter.unit_number)
  frame.add{
    type = "label",
    caption = {"stellar-energy.transmitter-gui-current",
      tostring(linked_receiver_id or "-")}
  }
  local buttons = frame.add{type = "flow", direction = "horizontal"}
  buttons.add{
    type = "button", name = APPLY,
    caption = {"stellar-energy.transmitter-gui-apply"},
    enabled = #candidates > 0
  }
  buttons.add{type = "button", name = CLOSE, caption = {"stellar-energy.transmitter-gui-close"}}
  storage.stellar_energy_transmitter_gui = storage.stellar_energy_transmitter_gui or {}
  storage.stellar_energy_transmitter_gui[player.index] = {
    entity = transmitter,
    candidates = candidates,
    selected_index = (#candidates > 0) and 1 or nil
  }
  player.opened = frame
end

function M.handle_opened(event)
  local entity = event.entity
  if not (entity and entity.valid) then return false end
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return false end

  destroy_receiver_info(player)
  if entity.name == "stellar-concentrated-starlight-receiver" then
    draw_receiver_info(player, entity)
    -- Keep the vanilla entity/fluidbox GUI open. This info frame is only
    -- an additional screen panel and must not become player.opened.
    return false
  end
  if entity.name == "stellar-concentrated-starlight-transmitter" then
    draw(player, entity)
    return true
  end
  return false
end

function M.on_gui_click(event)
  local element = event.element
  if not (element and element.valid) then return false end
  if element.name ~= APPLY and element.name ~= CLOSE and element.name ~= RECEIVER_CLOSE then return false end
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return true end
  local state = storage.stellar_energy_transmitter_gui
      and storage.stellar_energy_transmitter_gui[player.index]
  if element.name == RECEIVER_CLOSE then
    destroy_receiver_info(player)
    return true
  end
  if element.name == CLOSE then
    destroy(player)
    if storage.stellar_energy_transmitter_gui then
      storage.stellar_energy_transmitter_gui[player.index] = nil
    end
    return true
  end
  if not (state and state.entity and state.entity.valid) then
    player.print("Stellar Energy: передатчик больше не найден. Закрой GUI и открой его заново.")
    return true
  end

  local candidate = state.candidates[state.selected_index]
  if not candidate then
    player.print("Stellar Energy: не удалось определить выбранный приёмник. Закрой GUI передатчика и открой его снова.")
    return true
  end

  local ok, reason = transmission.assign(state.entity, candidate.unit_number)
  if not ok then
    player.print(reason)
  else
    player.print({"stellar-energy.transmitter-gui-assigned", candidate.unit_number})
    draw(player, state.entity)
  end
  return true
end

function M.on_gui_selection_state_changed(event)
  local element = event.element
  if not (element and element.valid and element.name == DROPDOWN) then return false end
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return true end
  local state = storage.stellar_energy_transmitter_gui
      and storage.stellar_energy_transmitter_gui[player.index]
  if state then
    state.selected_index = element.selected_index
  end
  return true
end

function M.refresh_receiver_info()
  for player_index, receiver in pairs(storage.stellar_energy_receiver_gui or {}) do
    local player = game.get_player(player_index)
    local frame = player and player.valid and player.gui.screen[RECEIVER_FRAME]
    if not (player and player.valid and receiver and receiver.valid and frame and frame.valid) then
      if not (frame and frame.valid) or not (receiver and receiver.valid) then
        if player and player.valid then destroy_receiver_info(player) end
        if storage.stellar_energy_receiver_gui then
          storage.stellar_energy_receiver_gui[player_index] = nil
        end
      end
    else
      local label = frame[RECEIVER_TRANSMITTER_LABEL]
      if label and label.valid then
        local transmitter_id = transmission.get_linked_transmitter_id(receiver.unit_number)
        label.caption = {"stellar-energy.receiver-linked-transmitter",
          transmitter_id and tostring(transmitter_id)
            or {"stellar-energy.receiver-not-connected"}}
      end
    end
  end
end

function M.on_gui_closed(event)
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return false end
  if event.gui_type == defines.gui_type.entity then
    destroy_receiver_info(player)
  end
  if not (event.element and event.element.valid
      and event.element.name == FRAME) then return false end
  if storage.stellar_energy_transmitter_gui then
    storage.stellar_energy_transmitter_gui[player.index] = nil
  end
  return true
end

return M
