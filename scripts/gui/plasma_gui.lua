local reactor_device = require("scripts.gui.devices.reactor")
local heater_device = require("scripts.gui.devices.heater")
local generator_device = require("scripts.gui.devices.generator")
local Constants = require("scripts.gui.core.constants")
local station_hub_gui = require("scripts.gui.station_hub_gui")
local docking_gui = require("scripts.stellar.docking")
local starlight_transmission_gui = require("scripts.gui.starlight_transmission_gui")

local gui = {}

local devices = {
  reactor_device,
  heater_device,
  generator_device
}

local devices_by_kind = {
  reactor = reactor_device,
  heater = heater_device,
  generator = generator_device
}

local function find_device(entity)
  for _, device in ipairs(devices) do
    if device.matches(entity) then
      return device
    end
  end
  return nil
end

local function destroy_frame(player)
  local frame = player.gui.screen[Constants.FRAME_NAME]
  if frame and frame.valid then
    frame.destroy()
  end
end

local function refresh_player_index(player_index)
  local state = storage.stellar_energy_gui
      and storage.stellar_energy_gui[player_index]

  if not state then return end

  local player = game.get_player(player_index)
  if not (player and player.valid) then
    storage.stellar_energy_gui[player_index] = nil
    return
  end

  local entity = state.entity
  local device = devices_by_kind[state.kind]
  local frame = player.gui.screen[Constants.FRAME_NAME]

  if not (device and device.matches(entity) and frame and frame.valid) then
    destroy_frame(player)
    storage.stellar_energy_gui[player_index] = nil
    return
  end

  if not device.refresh(player, entity) then
    destroy_frame(player)
    storage.stellar_energy_gui[player_index] = nil
  end
end

local function get_player_index(player_or_index)
  if type(player_or_index) == "number" then
    return player_or_index
  end

  if player_or_index then
    local ok, index = pcall(function()
      return player_or_index.index
    end)

    if ok and type(index) == "number" then
      return index
    end
  end

  return nil
end

function gui.register()
  storage.stellar_energy_gui = storage.stellar_energy_gui or {}

  script.on_event(defines.events.on_gui_opened, function(event)
    if station_hub_gui.handle_opened(event) then return end
    if starlight_transmission_gui.handle_opened(event) then return end

    local player = game.get_player(event.player_index)
    if not (player and player.valid) then return end

    if event.element and event.element.valid
        and event.element.name == Constants.FRAME_NAME then
      return
    end

    local device = find_device(event.entity)
    if not device then return end

    destroy_frame(player)
    storage.stellar_energy_gui[event.player_index] = {
      entity = event.entity,
      kind = device.kind
    }

    local frame = device.draw(player, event.entity)
    if frame and frame.valid then
      player.opened = frame
    end
  end)

  script.on_event(defines.events.on_gui_closed, function(event)
    if docking_gui.on_gui_closed(event) then return end
    if station_hub_gui.on_gui_closed(event) then return end
    if starlight_transmission_gui.on_gui_closed(event) then return end

    local player = game.get_player(event.player_index)
    if not (player and player.valid) then return end
    if not (event.element and event.element.valid) then return end
    if event.element.name ~= Constants.FRAME_NAME then return end

    destroy_frame(player)
    if storage.stellar_energy_gui then
      storage.stellar_energy_gui[event.player_index] = nil
    end
  end)

  script.on_event(defines.events.on_gui_selection_state_changed, function(event)
    if starlight_transmission_gui.on_gui_selection_state_changed(event) then return end
  end)

  script.on_event(defines.events.on_gui_click, function(event)
    if docking_gui.on_gui_click(event) then return end
    if station_hub_gui.on_gui_click(event) then return end
    if starlight_transmission_gui.on_gui_click(event) then return end

    local element = event.element
    if not (element and element.valid) then return end

    if element.name == "se_close_button" then
      local player = game.get_player(event.player_index)
      if player and player.valid then
        destroy_frame(player)
        if storage.stellar_energy_gui then
          storage.stellar_energy_gui[event.player_index] = nil
        end
      end
    end
  end)

  script.on_event(defines.events.on_tick, function(event)
    if event.tick % Constants.UPDATE_INTERVAL ~= 0 then return end

    starlight_transmission_gui.refresh_receiver_info()

    for player_index in pairs(storage.stellar_energy_gui or {}) do
      refresh_player_index(player_index)
    end
  end)
end

function gui.refresh_player(player_or_index)
  local player_index = get_player_index(player_or_index)
  if player_index then
    refresh_player_index(player_index)
  end
end

return gui
