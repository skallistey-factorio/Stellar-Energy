local transmission = require("scripts.stellar.starlight_transmission")
local M = {}

local FRAME = "se_starlight_transmitter_frame"
local DROPDOWN = "se_starlight_transmitter_receiver_dropdown"
local APPLY = "se_starlight_transmitter_apply"
local CLOSE = "se_starlight_transmitter_close"

local function destroy(player)
  local frame = player.gui.screen[FRAME]
  if frame and frame.valid then frame.destroy() end
end

local function draw(player, transmitter)
  destroy(player)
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
  local links = storage.stellar_energy_starlight_transmission
      and storage.stellar_energy_starlight_transmission.links
  frame.add{
    type = "label",
    caption = {"stellar-energy.transmitter-gui-current",
      tostring(links and links[transmitter.unit_number] or "-")}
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
    candidates = candidates
  }
  player.opened = frame
end

function M.handle_opened(event)
  local entity = event.entity
  if not (entity and entity.valid
      and entity.name == "stellar-concentrated-starlight-transmitter") then
    return false
  end
  local player = game.get_player(event.player_index)
  if player and player.valid then draw(player, entity) end
  return true
end

function M.on_gui_click(event)
  local element = event.element
  if not (element and element.valid) then return false end
  if element.name ~= APPLY and element.name ~= CLOSE then return false end
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return true end
  local state = storage.stellar_energy_transmitter_gui
      and storage.stellar_energy_transmitter_gui[player.index]
  if element.name == CLOSE then
    destroy(player)
    if storage.stellar_energy_transmitter_gui then
      storage.stellar_energy_transmitter_gui[player.index] = nil
    end
    return true
  end
  if state and state.entity and state.entity.valid then
    local frame = player.gui.screen[FRAME]
    local dropdown = frame and frame.valid and frame[DROPDOWN]
    local candidate = dropdown and state.candidates[dropdown.selected_index]
    if candidate then
      local ok, reason = transmission.assign(state.entity, candidate.unit_number)
      if not ok then
        player.print(reason)
      else
        player.print({"stellar-energy.transmitter-gui-assigned", candidate.unit_number})
        draw(player, state.entity)
      end
    end
  end
  return true
end

function M.on_gui_closed(event)
  local player = game.get_player(event.player_index)
  if not (player and player.valid and event.element and event.element.valid
      and event.element.name == FRAME) then return false end
  if storage.stellar_energy_transmitter_gui then
    storage.stellar_energy_transmitter_gui[player.index] = nil
  end
  return true
end

return M
