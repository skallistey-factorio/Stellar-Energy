local reactor_gui = require("scripts.gui.reactor_gui")
local heater_gui = require("scripts.gui.heater_gui")
local turbine_gui = require("scripts.gui.generator_gui")
local industrial_generator_gui = require("scripts.gui.industrial_generator_gui")
local Common = require("scripts.gui.gui_common")

local gui = {}

-- All three device interfaces share one event controller. Registering
-- on_gui_opened/on_gui_closed/on_tick separately in each module would cause
-- Factorio to replace the previously registered handler.
local modules = {
  reactor_gui,
  heater_gui,
  turbine_gui,
  industrial_generator_gui
}

local modules_by_kind = {
  reactor = reactor_gui,
  heater = heater_gui,
  turbine = turbine_gui,
  generator = industrial_generator_gui
}

local function find_module(entity)
  for _, module in ipairs(modules) do
    if module.matches(entity) then
      return module
    end
  end

  return nil
end

local function destroy_frame(player)
  local frame = player.gui.left[Common.FRAME_NAME]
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
  local module = modules_by_kind[state.kind]
  local frame = player.gui.left[Common.FRAME_NAME]

  if not (module and module.matches(entity) and frame and frame.valid) then
    destroy_frame(player)
    storage.stellar_energy_gui[player_index] = nil
    return
  end

  if not module.refresh(player, entity) then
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
    local player = game.get_player(event.player_index)
    if not (player and player.valid) then return end

    destroy_frame(player)
    storage.stellar_energy_gui[event.player_index] = nil

    local module = find_module(event.entity)
    if module then
      storage.stellar_energy_gui[event.player_index] = {
        entity = event.entity,
        kind = module.kind
      }

      module.draw(player, event.entity)
    end
  end)

  script.on_event(defines.events.on_gui_closed, function(event)
    local player = game.get_player(event.player_index)
    if not (player and player.valid) then return end

    destroy_frame(player)

    if storage.stellar_energy_gui then
      storage.stellar_energy_gui[event.player_index] = nil
    end
  end)

  script.on_event(defines.events.on_tick, function(event)
    if event.tick % Common.UPDATE_INTERVAL ~= 0 then return end

    for player_index in pairs(storage.stellar_energy_gui or {}) do
      refresh_player_index(player_index)
    end
  end)
end

-- Public helper accepts either a LuaPlayer or its numeric player index.
function gui.refresh_player(player_or_index)
  local player_index = get_player_index(player_or_index)
  if player_index then
    refresh_player_index(player_index)
  end
end

return gui
