local manager = require("scripts.maintenance.manager")
local M = {}
local PREFIX = "stellar-maintenance-"
local function destroy(player)
  if player.gui.screen[PREFIX .. "frame"] then player.gui.screen[PREFIX .. "frame"].destroy() end
end
local function open(player, entity)
  destroy(player)
  local record = manager.get_record(entity)
  local config = manager.get_config(entity.name)
  if not (record and config) then return end
  local frame = player.gui.screen.add{type="frame", name=PREFIX .. "frame",
    direction="vertical", caption={"", "Обслуживание: ", entity.localised_name}}
  frame.auto_center = true
  frame.add{type="label", caption="Состояние конструкций и ремонтные запасы"}
  for i, part in ipairs(record.constructions) do
    local row = frame.add{type="flow", direction="horizontal"}
    row.add{type="label", caption=part.name .. " — износ: " .. math.floor(part.wear) .. "%"}
    row.add{type="label", caption="Комплектов: " .. part.stock}
  end
  frame.add{type="label", caption="Общая эффективность: " ..
    math.floor((record.performance or 1) * 100) .. "%"}
  frame.add{type="button", name=PREFIX .. "close", caption="Закрыть"}
end
local function chain_event(event_id, callback)
  local previous = script.get_event_handler(event_id)
  script.on_event(event_id, function(event)
    if previous then previous(event) end
    callback(event)
  end)
end
function M.register()
  chain_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    local entity = event.entity
    if player and entity and entity.valid and manager.get_config(entity.name) then
      player.opened = nil
      open(player, entity)
    end
  end)
  chain_event(defines.events.on_gui_click, function(event)
    if event.element and event.element.valid and event.element.name == PREFIX .. "close" then
      destroy(game.get_player(event.player_index))
    end
  end)
end
return M
