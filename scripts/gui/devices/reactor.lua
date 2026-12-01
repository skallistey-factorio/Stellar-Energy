local ReactorDevice = {}

local Constants = require("scripts.gui.core.constants")
local Utils = require("scripts.gui.core.utils")
local Components = require("scripts.gui.components.components")
local ReactorData = require("scripts.gui.data_providers.reactor")
local balance = require("config.balance")

ReactorDevice.kind = "reactor"
ReactorDevice.entity_type = "fusion-reactor"
ReactorDevice.name_pattern = "^stellar%-plasma%-reactor%-mk[1-4]$"

ReactorDevice.fluid_specs = {
  {
    name = "stellar-plasma-cold-mk1",
    label = "stellar-energy.gui-cold-plasma",
    section = "input",
    color = Constants.FLUID_COLORS.cold
  },
  {
    name = "stellar-plasma-hot-mk1",
    label = "stellar-energy.gui-hot-plasma",
    section = "output",
    color = Constants.FLUID_COLORS.hot
  }
}

ReactorDevice.power_mode = "reactor"
-- Reactor power input display strings, built from the central config.
ReactorDevice.reactor_power = {}
for _, suffix in ipairs(balance.level_order) do
  ReactorDevice.reactor_power["stellar-plasma-reactor-" .. suffix] =
    Utils.format_power_text(balance.reactors[suffix].power_input)
end

ReactorDevice.show_temperature = false
ReactorDevice.temperature_specs = {
  {
    name = "core",
    label = "stellar-energy.gui-core-temperature",
    getter = function(entity)
      return ReactorData.get_temperature(entity)
    end,
    color = {r = 0.95, g = 0.4, b = 0.2}
  },
  {
    name = "target",
    label = "stellar-energy.gui-target-temperature",
    getter = function(entity)
      return ReactorData.get_target_temperature(entity.prototype)
    end,
    color = {r = 0.7, g = 0.8, b = 0.9}
  }
}

ReactorDevice.show_performance = true
ReactorDevice.performance_specs = {
  {
    name = "fluid_usage",
    label = "stellar-energy.gui-plasma-throughput",
    getter = function(entity)
      local prototype = entity.prototype
      return ReactorData.get_max_fluid_usage(prototype)
    end,
    formatter = function(value)
      return value and Utils.format_flow(value) or "-"
    end,
    color = {r = 0.6, g = 0.9, b = 0.6}
  },
  {
    name = "status_detail",
    label = "stellar-energy.gui-reactor-state",
    getter = function(entity)
      local operating, reason = ReactorData.get_reactor_state(entity)
      if operating and type(reason) == "string" then
        return {"stellar-energy.gui-reactor-state-" .. reason}
      end
      return {"stellar-energy.gui-unknown"}
    end,
    color = {r = 0.85, g = 0.85, b = 0.5}
  }
}

ReactorDevice.power_section_title = "stellar-energy.gui-power"

function ReactorDevice.matches(entity)
  if not (entity and entity.valid) then return false end
  return entity.type == ReactorDevice.entity_type
      and entity.name:match(ReactorDevice.name_pattern) ~= nil
end

function ReactorDevice.draw(player, entity)
  local old = player.gui.screen[Constants.FRAME_NAME]
  if old and old.valid then old.destroy() end

  local frame = player.gui.screen.add{
    type = "frame",
    name = Constants.FRAME_NAME,
    direction = "vertical",
    caption = ""
  }
  frame.style.width = Constants.DEFAULT_FRAME_WIDTH
  frame.auto_center = true

  local title_bar = frame.add{
    type = "flow",
    name = "se_title_bar",
    direction = "horizontal"
  }
  title_bar.style.horizontal_align = "center"
  title_bar.style.vertically_stretchable = false
  title_bar.style.minimal_width = Constants.DEFAULT_FRAME_WIDTH - 20
  title_bar.style.maximal_width = Constants.DEFAULT_FRAME_WIDTH - 20
  title_bar.style.height = 36
  title_bar.style.top_padding = 4
  title_bar.style.bottom_padding = 4
  title_bar.style.horizontal_spacing = 8

  local left_label = title_bar.add{
    type = "label",
    name = "se_mod_name",
    caption = {"stellar-energy.gui-title"},
    style = "frame_title"
  }
  left_label.style.left_padding = 8
  left_label.style.top_padding = 2
  left_label.drag_target = frame

  local left_spacer = title_bar.add{
    type = "empty-widget",
    name = "se_left_spacer",
    style = "draggable_space_header"
  }
  left_spacer.style.horizontally_stretchable = true
  left_spacer.style.vertically_stretchable = true
  left_spacer.drag_target = frame

  local title_label = title_bar.add{
    type = "label",
    name = "se_title_label",
    caption = entity.localised_name,
    style = "frame_title"
  }
  title_label.style.top_padding = 2
  title_label.drag_target = frame

  local right_spacer = title_bar.add{
    type = "empty-widget",
    name = "se_right_spacer",
    style = "draggable_space_header"
  }
  right_spacer.style.horizontally_stretchable = true
  right_spacer.style.vertically_stretchable = true
  right_spacer.drag_target = frame

  local close_button = title_bar.add{
    type = "sprite-button",
    name = "se_close_button",
    sprite = "utility/close",
    hovered_sprite = "utility/close_black",
    clicked_sprite = "utility/close_black",
    style = "frame_action_button",
    tooltip = {"gui.close"}
  }
  close_button.style.left_padding = 0
  close_button.style.right_padding = 0
  close_button.style.top_padding = 0
  close_button.style.bottom_padding = 0
  close_button.style.minimal_width = 28
  close_button.style.maximal_width = 28
  close_button.style.minimal_height = 28
  close_button.style.maximal_height = 28

  local main_container = frame.add{
    type = "scroll-pane",
    name = "se_main_container",
    direction = "vertical",
    vertical_scroll_policy = "auto",
    horizontal_scroll_policy = "never"
  }
  main_container.style.horizontally_stretchable = true
  main_container.style.vertically_stretchable = true
  main_container.style.minimal_height = 450
  main_container.style.maximal_height = 550
  main_container.style.padding = 8
  main_container.style.extra_bottom_padding_when_activated = 0
  main_container.style.extra_left_padding_when_activated = 0
  main_container.style.extra_right_padding_when_activated = 0

  local content = main_container.add{
    type = "flow",
    name = "se_content",
    direction = "vertical"
  }
  content.style.horizontally_stretchable = true
  content.style.vertically_stretchable = false
  content.style.horizontal_align = "center"
  content.style.left_padding = 25
  content.style.right_padding = 10
  content.style.top_padding = 8
  content.style.bottom_padding = 14

  local data_entity = ReactorData.get_core_entity(entity) or entity

  Components.create_header_bar(content, entity, ReactorDevice, data_entity)
  Components.create_reason_bar(content, data_entity, ReactorDevice)

  local last_section = nil
  for index, spec in ipairs(ReactorDevice.fluid_specs) do
    if spec.section ~= last_section then
      Components.create_section_header(content, "stellar-energy.gui-" .. spec.section .. "-resources", spec.section)
      last_section = spec.section
    end
    Components.create_fluid_row(content, index, spec, data_entity)
  end

  Components.create_fuel_section(content, data_entity, entity)

  return frame
end

function ReactorDevice.refresh(player, entity)
  if not ReactorDevice.matches(entity) then return false end

  local frame = player.gui.screen[Constants.FRAME_NAME]
  if not (frame and frame.valid) then return false end

  local title_bar = frame["se_title_bar"]
  if title_bar and title_bar.valid then
    local tl = title_bar["se_title_label"]
    if tl and tl.valid then tl.caption = entity.localised_name end
  end

  local content = frame["se_main_container"] and frame["se_main_container"]["se_content"]
  if not (content and content.valid) then return false end

  local data_entity = ReactorData.get_core_entity(entity) or entity

  Components.update_header_bar(content, entity, ReactorDevice, data_entity)
  Components.update_reason_bar(content, data_entity, ReactorDevice)

  for index, spec in ipairs(ReactorDevice.fluid_specs) do
    Components.update_fluid_row(content, index, spec, data_entity)
  end

  Components.update_fuel_section(content, data_entity)

  return true
end

function ReactorDevice.get_close_button_name()
  return Constants.FRAME_NAME .. ".se_title_bar.se_close_button"
end

return ReactorDevice
