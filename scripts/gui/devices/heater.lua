local HeaterDevice = {}

local Constants = require("scripts.gui.core.constants")
local Utils = require("scripts.gui.core.utils")
local Components = require("scripts.gui.components.components")
local HeaterData = require("scripts.gui.data_providers.heater")

HeaterDevice.kind = "heater"
HeaterDevice.entity_type = "boiler"
HeaterDevice.name_pattern = "^stellar%-plasma%-heater%-mk[1-4]$"

-- Base fluid specs template - will be populated per-tier in draw/refresh
HeaterDevice.fluid_specs = {}

HeaterDevice.power_mode = "heater"
HeaterDevice.show_temperature = true
HeaterDevice.temperature_specs = {
  {
    name = "heater",
    label = "stellar-energy.gui-heater-temperature",
    getter = function(entity)
      return HeaterData.get_temperature(entity)
    end,
    color = {r = 0.95, g = 0.5, b = 0.2}
  },
  {
    name = "target",
    label = "stellar-energy.gui-target-temperature",
    getter = function(entity)
      return HeaterData.get_target_temperature(entity.prototype)
    end,
    color = {r = 0.7, g = 0.8, b = 0.9}
  },
  {
    name = "plasma_input",
    label = "stellar-energy.gui-plasma-input-temperature",
    getter = function(entity)
      return HeaterData.get_plasma_input_temperature(entity.prototype)
    end,
    color = {r = 0.6, g = 0.9, b = 0.6}
  }
}

HeaterDevice.show_performance = true
HeaterDevice.performance_specs = {
  {
    name = "thermal_load",
    label = "stellar-energy.gui-plasma-thermal-load",
    getter = function(entity)
      return HeaterData.get_thermal_load(entity.prototype)
    end,
    formatter = function(value)
      return Utils.format_watts(value)
    end,
    color = {r = 0.95, g = 0.7, b = 0.15}
  },
  {
    name = "plasma_usage",
    label = "stellar-energy.gui-plasma-consumption",
    getter = function(entity)
      return HeaterData.get_plasma_usage(entity.prototype)
    end,
    formatter = function(value)
      return value and Utils.format_flow(value) or "-"
    end,
    color = {r = 0.6, g = 0.9, b = 0.6}
  },
  {
    name = "effectivity",
    label = "stellar-energy.gui-effectiveness",
    getter = function(entity)
      return HeaterData.get_effectivity(entity.prototype)
    end,
    formatter = function(value)
      return string.format("%.0f%%", value * 100)
    end,
    color = {r = 0.8, g = 0.9, b = 0.95}
  }
}

HeaterDevice.power_section_title = "stellar-energy.gui-thermal-power"

-- Helper to get tier suffix from entity name
local function get_tier_suffix(entity)
  return entity.name:match("(mk[1-4])$")
end

-- Build fluid specs for a specific tier
local function build_fluid_specs(suffix)
  local steam_name = "stellar-steam-" .. suffix
  return {
    {
      name = "water",
      label = "stellar-energy.gui-water",
      section = "input",
      color = Constants.FLUID_COLORS.water
    },
    {
      name = "stellar-plasma-hot-" .. suffix,
      label = "stellar-energy.gui-hot-plasma",
      section = "input",
      color = Constants.FLUID_COLORS.hot
    },
    {
      name = steam_name,
      label = "stellar-energy.gui-steam",
      section = "output",
      color = Constants.FLUID_COLORS.steam
    },
    {
      name = "stellar-plasma-cold-" .. suffix,
      label = "stellar-energy.gui-cold-plasma",
      section = "output",
      color = Constants.FLUID_COLORS.cold
    }
  }
end

function HeaterDevice.matches(entity)
  if not (entity and entity.valid) then return false end
  return entity.type == HeaterDevice.entity_type
      and entity.name:match(HeaterDevice.name_pattern) ~= nil
end

function HeaterDevice.draw(player, entity)
  local old = player.gui.screen[Constants.FRAME_NAME]
  if old and old.valid then old.destroy() end

  local suffix = get_tier_suffix(entity)
  HeaterDevice.fluid_specs = build_fluid_specs(suffix)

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

  Components.create_header_bar(content, entity, HeaterDevice)
  Components.create_reason_bar(content, entity, HeaterDevice)

  local last_section = nil
  for index, spec in ipairs(HeaterDevice.fluid_specs) do
    if spec.section ~= last_section then
      Components.create_section_header(content, "stellar-energy.gui-" .. spec.section .. "-resources", spec.section)
      last_section = spec.section
    end
    Components.create_fluid_row(content, index, spec, entity)
  end


  return frame
end

function HeaterDevice.refresh(player, entity)
  if not HeaterDevice.matches(entity) then return false end

  local suffix = get_tier_suffix(entity)
  HeaterDevice.fluid_specs = build_fluid_specs(suffix)

  local frame = player.gui.screen[Constants.FRAME_NAME]
  if not (frame and frame.valid) then return false end

  local content = frame["se_main_container"] and frame["se_main_container"]["se_content"]
  if not (content and content.valid) then return false end

  Components.update_header_bar(content, entity, HeaterDevice)
  Components.update_reason_bar(content, entity, HeaterDevice)

  for index, spec in ipairs(HeaterDevice.fluid_specs) do
    Components.update_fluid_row(content, index, spec, entity)
  end


  return true
end

function HeaterDevice.get_close_button_name()
  return Constants.FRAME_NAME .. ".se_title_bar.se_close_button"
end

return HeaterDevice