local Components = {}

local Constants = require("scripts.gui.core.constants")
local Utils = require("scripts.gui.core.utils")

function Components.create_header_bar(parent, entity, config)
  local header = parent.add{
    type = "flow",
    name = "se_header_bar",
    direction = "horizontal"
  }
  header.style.horizontal_align = "center"
  header.style.vertically_stretchable = false
  header.style.minimal_width = Constants.DEFAULT_FRAME_WIDTH - 20
  header.style.maximal_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local icon = header.add{
    type = "sprite",
    name = "se_entity_icon",
    sprite = "entity/" .. entity.name,
    resize_to_sprite = false
  }
  icon.style.minimal_width = 40
  icon.style.minimal_height = 40
  icon.style.maximal_width = 40
  icon.style.maximal_height = 40

  local name_label = header.add{
    type = "label",
    name = "se_entity_name",
    caption = entity.localised_name,
    style = "caption_label"
  }
  name_label.style.font = "default-bold"
  name_label.style.top_padding = 6
  name_label.style.left_padding = 8
  name_label.style.right_padding = 8
  name_label.style.horizontally_stretchable = true

  local status_flow = header.add{
    type = "flow",
    name = "se_status_flow",
    direction = "horizontal"
  }
  status_flow.style.horizontally_stretchable = true
  status_flow.style.horizontal_align = "right"
  status_flow.style.right_padding = 8

  local status_label = status_flow.add{
    type = "label",
    name = "se_status",
    caption = {"stellar-energy.gui-status", Utils.status_caption(entity)},
    style = "bold_label"
  }
  status_label.style.top_padding = 6
  status_label.style.right_padding = 4
  status_label.style.font_color = {r = 0.6, g = 0.9, b = 0.4}

  return header
end

function Components.update_header_bar(parent, entity, config)
  local header = parent["se_header_bar"]
  if not (header and header.valid) then return end

  local name_label = header["se_entity_name"]
  if name_label and name_label.valid then
    name_label.caption = entity.localised_name
  end

  local icon = header["se_entity_icon"]
  if icon and icon.valid then
    icon.sprite = "entity/" .. entity.name
  end

  local status_label = header["se_status_flow"] and header["se_status_flow"]["se_status"]
  if status_label and status_label.valid then
    status_label.caption = {"stellar-energy.gui-status", Utils.status_caption(entity)}
  end
end

function Components.create_reason_bar(parent, entity, config)
  local flow = parent.add{
    type = "flow",
    name = "se_reason_bar",
    direction = "horizontal"
  }
  flow.style.horizontal_align = "center"
  flow.style.vertically_stretchable = false
  flow.style.minimal_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local label = flow.add{
    type = "label",
    name = "se_reason",
    caption = {"stellar-energy.gui-reason", Utils.reason_caption(entity, config)},
    style = "label"
  }
  label.style.font_color = {r = 0.85, g = 0.85, b = 0.6}
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.horizontally_stretchable = true

  return flow
end

function Components.update_reason_bar(parent, entity, config)
  local flow = parent["se_reason_bar"]
  if not (flow and flow.valid) then return end
  local label = flow["se_reason"]
  if label and label.valid then
    label.caption = {"stellar-energy.gui-reason", Utils.reason_caption(entity, config)}
  end
end

function Components.create_section_header(parent, title_key, section_name)
  local flow = parent.add{
    type = "flow",
    name = "se_section_" .. section_name,
    direction = "horizontal"
  }
  flow.style.horizontal_align = "left"
  flow.style.vertically_stretchable = false
  flow.style.top_padding = 4
  flow.style.bottom_padding = 2
  flow.style.minimal_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local line1 = flow.add{type = "line", direction = "horizontal"}
  line1.style.horizontally_stretchable = true
  line1.style.minimal_width = 60

  local label = flow.add{
    type = "label",
    name = "se_section_label_" .. section_name,
    caption = {title_key},
    style = "bold_label"
  }
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.font_color = {r = 0.9, g = 0.9, b = 0.9}

  local line2 = flow.add{type = "line", direction = "horizontal"}
  line2.style.horizontally_stretchable = true
  line2.style.minimal_width = 60

  return flow
end

function Components.create_fluid_row(parent, index, spec, entity)
  local expected = Utils.level_name(spec.name, entity)
  local actual_index = Utils.fluid_index(entity, expected, index, Constants.MAX_FLUID_ROWS)
  local fluid, amount, capacity = Utils.fluid_data(entity, actual_index)
  local color = spec.color or Constants.FLUID_COLORS.generic

  local row = parent.add{
    type = "flow",
    name = "se_fluid_row_" .. index,
    direction = "horizontal"
  }
  row.style.horizontal_align = "left"
  row.style.vertically_stretchable = false
  row.style.minimal_width = Constants.DEFAULT_FRAME_WIDTH - 20
  row.style.top_padding = 2
  row.style.bottom_padding = 2

  local sprite = row.add{
    type = "sprite",
    name = "se_fluid_sprite_" .. index,
    sprite = "fluid/" .. expected
  }
  sprite.style.minimal_width = 32
  sprite.style.minimal_height = 32
  sprite.style.maximal_width = 32
  sprite.style.maximal_height = 32
  sprite.style.right_padding = 4

  local label = row.add{
    type = "label",
    name = "se_fluid_label_" .. index,
    caption = {spec.label},
    style = "bold_label"
  }
  label.style.minimal_width = 110
  label.style.top_padding = 6
  label.style.right_padding = 8

  local bar = row.add{
    type = "progressbar",
    name = "se_fluid_bar_" .. index,
    value = 0
  }
  bar.style.horizontally_stretchable = true
  bar.style.minimal_width = 180
  bar.style.maximal_width = 240
  bar.style.top_padding = 4
  bar.style.right_padding = 8

  local info = row.add{
    type = "label",
    name = "se_fluid_info_" .. index,
    caption = ""
  }
  info.style.minimal_width = 140
  info.style.top_padding = 6
  info.style.font_color = {r = 0.8, g = 0.8, b = 0.8}

  local actual_name = fluid and {"fluid-name." .. fluid.name} or {"stellar-energy.gui-empty"}
  local temperature = fluid and Utils.format_temperature(fluid.temperature) or "-"
  info.caption = {
    "stellar-energy.gui-fluid-info",
    actual_name,
    Utils.format_amount(amount),
    Utils.format_amount(capacity),
    temperature
  }

  Utils.set_progress(bar, amount, capacity, color)

  return row
end

function Components.update_fluid_row(parent, index, spec, entity)
  local row = parent["se_fluid_row_" .. index]
  if not (row and row.valid) then return end

  local expected = Utils.level_name(spec.name, entity)
  local actual_index = Utils.fluid_index(entity, expected, index, Constants.MAX_FLUID_ROWS)
  local fluid, amount, capacity = Utils.fluid_data(entity, actual_index)
  local color = spec.color or Constants.FLUID_COLORS.generic

  local sprite = row["se_fluid_sprite_" .. index]
  if sprite and sprite.valid then
    sprite.sprite = "fluid/" .. expected
  end

  local label = row["se_fluid_label_" .. index]
  if label and label.valid then
    label.caption = {spec.label}
  end

  local bar = row["se_fluid_bar_" .. index]
  Utils.set_progress(bar, amount, capacity, color)

  local info = row["se_fluid_info_" .. index]
  if info and info.valid then
    local actual_name = fluid and {"fluid-name." .. fluid.name} or {"stellar-energy.gui-empty"}
    local temperature = fluid and Utils.format_temperature(fluid.temperature) or "-"
    info.caption = {
      "stellar-energy.gui-fluid-info",
      actual_name,
      Utils.format_amount(amount),
      Utils.format_amount(capacity),
      temperature
    }
  end
end

function Components.create_fuel_section(parent, entity)
  local frame_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local heading = parent.add{
    type = "flow",
    name = "se_fuel_heading",
    direction = "horizontal"
  }
  heading.style.horizontal_align = "left"
  heading.style.vertically_stretchable = false
  heading.style.minimal_width = frame_width
  heading.style.top_padding = 4
  heading.style.bottom_padding = 2

  local line1 = heading.add{type = "line", direction = "horizontal"}
  line1.style.horizontally_stretchable = true
  line1.style.minimal_width = 60

  local label = heading.add{
    type = "label",
    name = "se_fuel_label",
    caption = {"stellar-energy.gui-fuel"},
    style = "bold_label"
  }
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.font_color = {r = 0.9, g = 0.9, b = 0.9}

  local line2 = heading.add{type = "line", direction = "horizontal"}
  line2.style.horizontally_stretchable = true
  line2.style.minimal_width = 60

  local fuel_name = nil
  local amount = 0
  local capacity = 0
  local burning_name = nil
  local expected_fuel = Utils.expected_fuel(entity)

  local inventory_ok, inventory = pcall(function()
    return entity.get_fuel_inventory()
  end)

  if inventory_ok and inventory and inventory.valid then
    local contents_ok, contents = pcall(function()
      return inventory.get_contents()
    end)
    if contents_ok and type(contents) == "table" then
      for _, stack in pairs(contents) do
        if stack and type(stack.name) == "string" then
          fuel_name = fuel_name or stack.name
          amount = amount + (tonumber(stack.count) or 0)
        end
      end
    end
    local size = #inventory
    local stack_size = 1
    if fuel_name and prototypes.item[fuel_name] then
      stack_size = prototypes.item[fuel_name].stack_size or 1
    end
    capacity = size * stack_size
  end

  local burner_ok, burner = pcall(function()
    return entity.burner
  end)
  if burner_ok and burner then
    local burning_ok, burning = pcall(function()
      return burner.currently_burning
    end)
    if burning_ok and burning then
      local name_ok, name = pcall(function()
        return burning.name
      end)
      if name_ok and type(name) == "string" then
        burning_name = name
      end
    end
  end

  if burning_name then fuel_name = burning_name end

  local flow = parent.add{
    type = "flow",
    name = "se_fuel_row",
    direction = "horizontal"
  }
  flow.style.horizontal_align = "left"
  flow.style.vertically_stretchable = false
  flow.style.minimal_width = frame_width
  flow.style.top_padding = 2
  flow.style.bottom_padding = 2

  local sprite = flow.add{
    type = "sprite",
    name = "se_fuel_sprite",
    sprite = "item/" .. (fuel_name or expected_fuel),
    visible = fuel_name ~= nil
  }
  sprite.style.minimal_width = 32
  sprite.style.minimal_height = 32
  sprite.style.maximal_width = 32
  sprite.style.maximal_height = 32
  sprite.style.right_padding = 4

  local info = flow.add{
    type = "label",
    name = "se_fuel_info",
    caption = ""
  }
  info.style.minimal_width = 110
  info.style.top_padding = 6
  info.style.right_padding = 8
  info.style.font_color = {r = 0.85, g = 0.85, b = 0.5}

  local bar = flow.add{
    type = "progressbar",
    name = "se_fuel_bar",
    value = 0
  }
  bar.style.horizontally_stretchable = true
  bar.style.minimal_width = 180
  bar.style.maximal_width = 240
  bar.style.top_padding = 4
  bar.style.right_padding = 8

  local burning_label = flow.add{
    type = "label",
    name = "se_fuel_burning",
    caption = ""
  }
  burning_label.style.minimal_width = 140
  burning_label.style.top_padding = 6
  burning_label.style.font_color = {r = 0.7, g = 0.9, b = 0.5}

  if fuel_name then
    info.caption = {
      "stellar-energy.gui-fuel-entry",
      {"item-name." .. fuel_name},
      amount,
      Utils.format_amount(capacity)
    }
  else
    info.caption = {
      "stellar-energy.gui-fuel-entry",
      "-",
      amount,
      Utils.format_amount(capacity)
    }
  end

  Utils.set_progress(bar, amount, capacity, Constants.FLUID_COLORS.fuel)

  if burning_name then
    burning_label.caption = {"stellar-energy.gui-fuel-burning", {"item-name." .. burning_name}}
  end

  return {heading = heading, flow = flow}
end

function Components.update_fuel_section(parent, entity)
  local heading = parent["se_fuel_heading"]
  local flow = parent["se_fuel_row"]
  if not (flow and flow.valid) then return end

  local fuel_name = nil
  local amount = 0
  local capacity = 0
  local burning_name = nil
  local expected_fuel = Utils.expected_fuel(entity)

  local inventory_ok, inventory = pcall(function()
    return entity.get_fuel_inventory()
  end)

  if inventory_ok and inventory and inventory.valid then
    local contents_ok, contents = pcall(function()
      return inventory.get_contents()
    end)
    if contents_ok and type(contents) == "table" then
      for _, stack in pairs(contents) do
        if stack and type(stack.name) == "string" then
          fuel_name = fuel_name or stack.name
          amount = amount + (tonumber(stack.count) or 0)
        end
      end
    end
    local size = #inventory
    local stack_size = 1
    if fuel_name and prototypes.item[fuel_name] then
      stack_size = prototypes.item[fuel_name].stack_size or 1
    end
    capacity = size * stack_size
  end

  local burner_ok, burner = pcall(function()
    return entity.burner
  end)
  if burner_ok and burner then
    local burning_ok, burning = pcall(function()
      return burner.currently_burning
    end)
    if burning_ok and burning then
      local name_ok, name = pcall(function()
        return burning.name
      end)
      if name_ok and type(name) == "string" then
        burning_name = name
      end
    end
  end

  if burning_name then fuel_name = burning_name end

  local sprite = flow["se_fuel_sprite"]
  if sprite and sprite.valid then
    if fuel_name and prototypes.item[fuel_name] then
      sprite.sprite = "item/" .. fuel_name
      sprite.visible = true
    else
      sprite.visible = false
    end
  end

  local info = flow["se_fuel_info"]
  if info and info.valid then
    if fuel_name then
      info.caption = {
        "stellar-energy.gui-fuel-entry",
        {"item-name." .. fuel_name},
        amount,
        Utils.format_amount(capacity)
      }
    else
      info.caption = {
        "stellar-energy.gui-fuel-entry",
        "-",
        amount,
        Utils.format_amount(capacity)
      }
    end
  end

  local bar = flow["se_fuel_bar"]
  Utils.set_progress(bar, amount, capacity, Constants.FLUID_COLORS.fuel)

  local burning_label = flow["se_fuel_burning"]
  if burning_label and burning_label.valid then
    if burning_name then
      burning_label.caption = {"stellar-energy.gui-fuel-burning", {"item-name." .. burning_name}}
    else
      burning_label.caption = ""
    end
  end
end

function Components.create_power_section(parent, entity, config)
  local frame_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local heading = parent.add{
    type = "flow",
    name = "se_power_heading",
    direction = "horizontal"
  }
  heading.style.horizontal_align = "left"
  heading.style.vertically_stretchable = false
  heading.style.minimal_width = frame_width
  heading.style.top_padding = 4
  heading.style.bottom_padding = 2

  local line1 = heading.add{type = "line", direction = "horizontal"}
  line1.style.horizontally_stretchable = true
  line1.style.minimal_width = 60

  local label = heading.add{
    type = "label",
    name = "se_power_label",
    caption = config.power_section_title or {"stellar-energy.gui-power"},
    style = "bold_label"
  }
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.font_color = {r = 0.9, g = 0.9, b = 0.9}

  local line2 = heading.add{type = "line", direction = "horizontal"}
  line2.style.horizontally_stretchable = true
  line2.style.minimal_width = 60

  local flow = parent.add{
    type = "flow",
    name = "se_power_flow",
    direction = "vertical"
  }
  flow.style.horizontal_align = "left"
  flow.style.vertically_stretchable = false
  flow.style.minimal_width = frame_width
  flow.style.top_padding = 2
  flow.style.bottom_padding = 2

  local power_label = flow.add{
    type = "label",
    name = "se_power",
    caption = ""
  }
  power_label.style.minimal_width = frame_width
  power_label.style.left_padding = 16
  power_label.style.top_padding = 2
  power_label.style.bottom_padding = 2
  power_label.style.font_color = {r = 0.8, g = 0.95, b = 0.6}

  local max_label = flow.add{
    type = "label",
    name = "se_power_max",
    caption = ""
  }
  max_label.style.minimal_width = frame_width
  max_label.style.left_padding = 16
  max_label.style.top_padding = 2
  max_label.style.bottom_padding = 2
  max_label.style.font_color = {r = 0.7, g = 0.8, b = 0.9}

  local flow_label = flow.add{
    type = "label",
    name = "se_flow",
    caption = ""
  }
  flow_label.style.minimal_width = frame_width
  flow_label.style.left_padding = 16
  flow_label.style.top_padding = 2
  flow_label.style.bottom_padding = 2
  flow_label.style.font_color = {r = 0.7, g = 0.8, b = 0.9}

  local prototype = entity.prototype

  if config.power_mode == "turbine" then
    local max_output = Utils.call_prototype_number(prototype, "get_max_power_output")
    local fluid_flow = Utils.call_prototype_number(prototype, "get_fluid_usage_per_tick")

    power_label.caption = {"stellar-energy.gui-current-output", Utils.format_energy_per_tick(entity.energy_generated_last_tick)}
    max_label.caption = {"stellar-energy.gui-maximum-output", Utils.format_watts(max_output)}
    flow_label.caption = {"stellar-energy.gui-maximum-steam-flow", Utils.format_flow(fluid_flow)}

  elseif config.power_mode == "reactor" then
    power_label.caption = {"stellar-energy.gui-power-input", config.reactor_power[entity.name] or "-"}
    max_label.caption = ""
    flow_label.caption = ""

  else
    power_label.caption = {"stellar-energy.gui-thermal-load", Utils.format_watts(prototype.energy_usage)}
    max_label.caption = ""
    flow_label.caption = ""
  end

  return {heading = heading, flow = flow}
end

function Components.update_power_section(parent, entity, config)
  local flow = parent["se_power_flow"]
  if not (flow and flow.valid) then return end

  local prototype = entity.prototype

  local power_label = flow["se_power"]
  local max_label = flow["se_power_max"]
  local flow_label = flow["se_flow"]

  if config.power_mode == "turbine" then
    local max_output = Utils.call_prototype_number(prototype, "get_max_power_output")
    local fluid_flow = Utils.call_prototype_number(prototype, "get_fluid_usage_per_tick")

    if power_label and power_label.valid then
      power_label.caption = {"stellar-energy.gui-current-output", Utils.format_energy_per_tick(entity.energy_generated_last_tick)}
    end
    if max_label and max_label.valid then
      max_label.caption = {"stellar-energy.gui-maximum-output", Utils.format_watts(max_output)}
    end
    if flow_label and flow_label.valid then
      flow_label.caption = {"stellar-energy.gui-maximum-steam-flow", Utils.format_flow(fluid_flow)}
    end

  elseif config.power_mode == "reactor" then
    if power_label and power_label.valid then
      power_label.caption = {"stellar-energy.gui-power-input", config.reactor_power[entity.name] or "-"}
    end
    if max_label and max_label.valid then max_label.caption = "" end
    if flow_label and flow_label.valid then flow_label.caption = "" end

  else
    if power_label and power_label.valid then
      power_label.caption = {"stellar-energy.gui-thermal-load", Utils.format_watts(prototype.energy_usage)}
    end
    if max_label and max_label.valid then max_label.caption = "" end
    if flow_label and flow_label.valid then flow_label.caption = "" end
  end
end

function Components.create_temperature_section(parent, entity, config)
  if not config.show_temperature then return nil end

  local frame_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local heading = parent.add{
    type = "flow",
    name = "se_temp_heading",
    direction = "horizontal"
  }
  heading.style.horizontal_align = "left"
  heading.style.vertically_stretchable = false
  heading.style.minimal_width = frame_width
  heading.style.top_padding = 4
  heading.style.bottom_padding = 2

  local line1 = heading.add{type = "line", direction = "horizontal"}
  line1.style.horizontally_stretchable = true
  line1.style.minimal_width = 60

  local label = heading.add{
    type = "label",
    name = "se_temp_label",
    caption = {"stellar-energy.gui-temperature"},
    style = "bold_label"
  }
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.font_color = {r = 0.9, g = 0.9, b = 0.9}

  local line2 = heading.add{type = "line", direction = "horizontal"}
  line2.style.horizontally_stretchable = true
  line2.style.minimal_width = 60

  local flow = parent.add{
    type = "flow",
    name = "se_temp_flow",
    direction = "vertical"
  }
  flow.style.horizontal_align = "left"
  flow.style.vertically_stretchable = false
  flow.style.minimal_width = frame_width
  flow.style.top_padding = 2
  flow.style.bottom_padding = 2

  local temp_labels = {}

  for _, temp_spec in ipairs(config.temperature_specs or {}) do
    local temp = temp_spec.getter(entity)
    local label = flow.add{
      type = "label",
      name = "se_temp_" .. temp_spec.name,
      caption = {temp_spec.label, Utils.format_temperature(temp)}
    }
    label.style.minimal_width = frame_width
    label.style.left_padding = 16
    label.style.top_padding = 2
    label.style.bottom_padding = 2
    label.style.font_color = temp_spec.color or {r = 0.85, g = 0.85, b = 0.85}
    temp_labels[temp_spec.name] = label
  end

  return {heading = heading, flow = flow, labels = temp_labels}
end

function Components.update_temperature_section(parent, entity, config)
  local flow = parent["se_temp_flow"]
  if not (flow and flow.valid) then return end

  for _, temp_spec in ipairs(config.temperature_specs or {}) do
    local label = flow["se_temp_" .. temp_spec.name]
    if label and label.valid then
      local temp = temp_spec.getter(entity)
      label.caption = {temp_spec.label, Utils.format_temperature(temp)}
    end
  end
end

function Components.create_performance_section(parent, entity, config)
  if not config.show_performance then return nil end

  local frame_width = Constants.DEFAULT_FRAME_WIDTH - 20

  local heading = parent.add{
    type = "flow",
    name = "se_perf_heading",
    direction = "horizontal"
  }
  heading.style.horizontal_align = "left"
  heading.style.vertically_stretchable = false
  heading.style.minimal_width = frame_width
  heading.style.top_padding = 4
  heading.style.bottom_padding = 2

  local line1 = heading.add{type = "line", direction = "horizontal"}
  line1.style.horizontally_stretchable = true
  line1.style.minimal_width = 60

  local label = heading.add{
    type = "label",
    name = "se_perf_label",
    caption = {"stellar-energy.gui-performance"},
    style = "bold_label"
  }
  label.style.left_padding = 8
  label.style.right_padding = 8
  label.style.font_color = {r = 0.9, g = 0.9, b = 0.9}

  local line2 = heading.add{type = "line", direction = "horizontal"}
  line2.style.horizontally_stretchable = true
  line2.style.minimal_width = 60

  local flow = parent.add{
    type = "flow",
    name = "se_perf_flow",
    direction = "vertical"
  }
  flow.style.horizontal_align = "left"
  flow.style.vertically_stretchable = false
  flow.style.minimal_width = frame_width
  flow.style.top_padding = 2
  flow.style.bottom_padding = 2

  local perf_labels = {}

  for _, perf_spec in ipairs(config.performance_specs or {}) do
    local label = flow.add{
      type = "label",
      name = "se_perf_" .. perf_spec.name,
      caption = ""
    }
    label.style.minimal_width = frame_width
    label.style.left_padding = 16
    label.style.top_padding = 2
    label.style.bottom_padding = 2
    label.style.font_color = perf_spec.color or {r = 0.8, g = 0.9, b = 0.95}
    perf_labels[perf_spec.name] = label
  end

  return {heading = heading, flow = flow, labels = perf_labels}
end

function Components.update_performance_section(parent, entity, config)
  local flow = parent["se_perf_flow"]
  if not (flow and flow.valid) then return end

  for _, perf_spec in ipairs(config.performance_specs or {}) do
    local label = flow["se_perf_" .. perf_spec.name]
    if label and label.valid then
      local value = perf_spec.getter(entity)
      local formatted = perf_spec.formatter and perf_spec.formatter(value) or tostring(value)
      label.caption = {perf_spec.label, formatted}
    end
  end
end

function Components.create_custom_sections(parent, entity, config)
  if not config.custom_sections then return {} end

  local sections = {}

  for _, section_config in ipairs(config.custom_sections) do
    local section = section_config.create(parent, entity, config)
    if section then
      sections[section_config.name] = section
    end
  end

  return sections
end

function Components.update_custom_sections(parent, entity, config, sections)
  if not config.custom_sections then return end

  for _, section_config in ipairs(config.custom_sections) do
    local section = sections[section_config.name]
    if section and section_config.update then
      section_config.update(parent, entity, config, section)
    end
  end
end

function Components.destroy_custom_sections(frame, sections)
  for _, section in pairs(sections) do
    if section.heading and section.heading.valid then section.heading.destroy() end
    if section.flow and section.flow.valid then section.flow.destroy() end
  end
end

return Components