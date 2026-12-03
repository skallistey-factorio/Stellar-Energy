-- STELLAR ENERGY - CUSTOM STELLAR STATION HUB GUI
-- Replaces only the GUI of stellar-station-core-hub.
-- Ordinary Space Age platform hubs keep the native Factorio GUI.

local M = {}

local CORE_NAME = "stellar-station-core-hub"
local FRAME_NAME = "stellar-energy-station-hub-gui"
local MAIN_FRAME_NAME = "stellar-energy-station-hub-main"
local LOGIC_FRAME_NAME = "stellar-energy-station-logic-gui"
local CIRCUIT_FRAME_NAME = "stellar-energy-station-circuit-gui"
local HUB_INVENTORY = defines.inventory.hub_main
local HUB_TRASH_INVENTORY = defines.inventory.hub_trash
local REQUESTER_POINT = defines.logistic_member_index.space_platform_hub_requester
local REQUEST_SLOTS_PER_SECTION = 40

local function valid(object)
  return object and object.valid
end

local function get_state(player_index)
  return storage.stellar_energy_station_gui
    and storage.stellar_energy_station_gui[player_index]
end

local function get_hub(player_index)
  local state = get_state(player_index)
  local hub = state and state.hub
  if valid(hub) then return hub end
  return nil
end

local function get_platform(hub)
  local surface = valid(hub) and hub.surface
  return valid(surface) and surface.platform or nil
end

local function destroy_frame(player)
  local frame = player.gui.screen[FRAME_NAME]
  if valid(frame) then frame.destroy() end
  local main = player.gui.screen[MAIN_FRAME_NAME]
  if valid(main) then main.destroy() end
  local logic = player.gui.screen[LOGIC_FRAME_NAME]
  if valid(logic) then logic.destroy() end
end

local function add_label(parent, name, caption, style)
  return parent.add{
    type = "label",
    name = name,
    caption = caption,
    style = style or "caption_label"
  }
end

local function add_checkbox(parent, name, caption, checked, action)
  local element = parent.add{
    type = "checkbox",
    name = name,
    caption = caption,
    state = checked == true
  }
  element.tags = {se_action = action}
  return element
end

local function get_requester(hub)
  if not valid(hub) then return nil end
  local ok, point = pcall(function()
    return hub.get_logistic_point(REQUESTER_POINT)
  end)
  if ok and valid(point) then return point end
  return nil
end

local function get_sections(hub)
  local point = get_requester(hub)
  if not valid(point) then return {} end
  local result = {}
  for _, section in pairs(point.sections) do
    if valid(section) and section.is_manual then
      result[#result + 1] = section
    end
  end
  return result
end

local function item_value_from_filter(filter)
  local value = filter and filter.value
  if type(value) == "string" then
    return {name = value, quality = "normal"}
  end
  if type(value) == "table" and (value.type == nil or value.type == "item") then
    return {
      name = value.name,
      quality = value.quality,
      comparator = value.comparator
    }
  end
  return nil
end

local function build_request_section(parent, section)
  local scroll = parent.add{
    type = "scroll-pane",
    name = "se_station_request_scroll_" .. section.index,
    direction = "vertical"
  }
  scroll.style.maximal_height = 360
  scroll.style.minimal_width = 430

  local grid = scroll.add{
    type = "table",
    name = "se_station_request_grid_" .. section.index,
    column_count = 4
  }
  grid.style.horizontal_spacing = 8
  grid.style.vertical_spacing = 3

  add_label(grid, "se_request_item_header_" .. section.index, {"stellar-energy.station-gui-item"})
  add_label(grid, "se_request_amount_header_" .. section.index, {"stellar-energy.station-gui-amount"})
  add_label(grid, "se_request_minimum_header_" .. section.index, {"stellar-energy.station-gui-minimum-delivery"})
  add_label(grid, "se_request_import_header_" .. section.index, {"stellar-energy.station-gui-import-from"})

  for slot_index = 1, REQUEST_SLOTS_PER_SECTION do
    local filter = section.get_slot(slot_index)
    local item_value = item_value_from_filter(filter)
    local amount = filter and filter.min or 0
    local minimum_delivery = filter and filter.minimum_delivery_count or 0
    local import_from = filter and filter.import_from
    -- The space-location choose-elem-button accepts a location name string.
    -- Ignore non-string API values instead of passing them into LuaGuiElement.add.
    local import_location = type(import_from) == "string" and import_from or nil

    local selector = grid.add{
      type = "choose-elem-button",
      name = "se_station_request_item_" .. section.index .. "_" .. slot_index,
      elem_type = "item-with-quality",
      ["item-with-quality"] = item_value,
      tags = {
        se_action = "request-item",
        section_index = section.index,
        slot_index = slot_index
      }
    }
    selector.style.width = 40
    selector.style.height = 40

    local amount_input = grid.add{
      type = "textfield",
      name = "se_station_request_amount_" .. section.index .. "_" .. slot_index,
      text = tostring(amount or 0),
      numeric = true,
      allow_decimal = false,
      tags = {
        se_action = "request-amount",
        section_index = section.index,
        slot_index = slot_index
      }
    }
    amount_input.style.width = 72

    local minimum_input = grid.add{
      type = "textfield",
      name = "se_station_request_minimum_" .. section.index .. "_" .. slot_index,
      text = tostring(minimum_delivery or 0),
      numeric = true,
      allow_decimal = false,
      tags = {
        se_action = "request-minimum",
        section_index = section.index,
        slot_index = slot_index
      }
    }
    minimum_input.style.width = 72

    local import_selector = grid.add{
      type = "choose-elem-button",
      name = "se_station_request_import_" .. section.index .. "_" .. slot_index,
      elem_type = "space-location",
      ["space-location"] = import_location,
      tags = {
        se_action = "request-import",
        section_index = section.index,
        slot_index = slot_index
      }
    }
    import_selector.style.width = 40
    import_selector.style.height = 40
  end
end

local function build_requests(parent, hub)
  local section_frame = parent.add{
    type = "frame",
    name = "se_station_requests_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-requests"},
    style = "inside_shallow_frame"
  }
  section_frame.style.padding = 8

  local point = get_requester(hub)
  local sections = get_sections(hub)
  if not valid(point) then
    add_label(section_frame, "se_station_requests_unavailable",
      {"stellar-energy.station-gui-requests-unavailable"})
    return
  end

  local toolbar = section_frame.add{type = "flow", direction = "horizontal"}
  local add_button = toolbar.add{
    type = "button",
    name = "se_station_add_request_section",
    caption = {"stellar-energy.station-gui-add-section"},
    tags = {se_action = "add-section"}
  }

  if #sections == 0 then
    add_label(section_frame, "se_station_no_request_sections",
      {"stellar-energy.station-gui-no-sections"})
    return
  end

  local tabs = section_frame.add{
    type = "tabbed-pane",
    name = "se_station_request_tabs"
  }

  for _, section in ipairs(sections) do
    local tab = tabs.add{
      type = "tab",
      caption = type(section.group) == "string" and section.group ~= "" and section.group
        or {"stellar-energy.station-gui-section", section.index}
    }
    local content = tabs.add{
      type = "flow",
      name = "se_station_request_section_" .. section.index,
      direction = "vertical"
    }
    local section_toolbar = content.add{type = "flow", direction = "horizontal"}
    local group_name = section_toolbar.add{
      type = "textfield",
      name = "se_station_section_group_" .. section.index,
      text = section.group or "",
      tags = {se_action = "section-group", section_index = section.index}
    }
    group_name.style.width = 150
    local active_checkbox = section_toolbar.add{
      type = "checkbox",
      name = "se_station_section_active_" .. section.index,
      caption = {"stellar-energy.station-gui-section-active"},
      state = section.active,
      tags = {se_action = "section-active", section_index = section.index}
    }
    local multiplier = section_toolbar.add{
      type = "textfield",
      name = "se_station_section_multiplier_" .. section.index,
      text = tostring(section.multiplier or 1),
      numeric = true,
      allow_decimal = true,
      tags = {se_action = "section-multiplier", section_index = section.index}
    }
    multiplier.style.width = 60
    local remove_button = section_toolbar.add{
      type = "button",
      name = "se_station_remove_section_" .. section.index,
      caption = {"stellar-energy.station-gui-remove-section"},
      tags = {se_action = "remove-section", section_index = section.index}
    }
    tabs.add_tab(tab, content)
    build_request_section(content, section)
  end
end

local function build_circuit(parent, hub)
  local ok, behavior = pcall(function()
    return hub.get_or_create_control_behavior()
  end)
  if not ok or not valid(behavior) then
    add_label(parent, "se_station_circuit_unavailable",
      {"stellar-energy.station-gui-circuit-unavailable"})
    return
  end

  -- A permanent station has no route. Keep all route-related signals disabled.
  pcall(function()
    behavior.read_moving_from = false
    behavior.read_moving_to = false
    behavior.read_speed = false
  end)

  local input = behavior.input_networks or {red = true, green = true}
  local output = behavior.output_networks or {red = true, green = true}

  local input_frame = parent.add{
    type = "frame",
    name = "se_station_circuit_input_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-circuit-input"},
    style = "inside_shallow_frame"
  }
  input_frame.style.padding = 8
  local input_flow = input_frame.add{type = "flow", direction = "horizontal"}
  add_checkbox(input_flow, "se_station_input_red",
    {"stellar-energy.station-gui-red-wire"}, input.red, "input-red")
  add_checkbox(input_flow, "se_station_input_green",
    {"stellar-energy.station-gui-green-wire"}, input.green, "input-green")

  local output_frame = parent.add{
    type = "frame",
    name = "se_station_circuit_output_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-circuit-output"},
    style = "inside_shallow_frame"
  }
  output_frame.style.padding = 8
  local output_flow = output_frame.add{type = "flow", direction = "horizontal"}
  add_checkbox(output_flow, "se_station_output_red",
    {"stellar-energy.station-gui-red-wire"}, output.red, "output-red")
  add_checkbox(output_flow, "se_station_output_green",
    {"stellar-energy.station-gui-green-wire"}, output.green, "output-green")

  local signals_frame = parent.add{
    type = "frame",
    name = "se_station_circuit_signals_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-signals"},
    style = "inside_shallow_frame"
  }
  signals_frame.style.padding = 8
  add_checkbox(signals_frame, "se_station_read_contents",
    {"stellar-energy.station-gui-read-contents"}, behavior.read_contents, "read-contents")
  add_checkbox(signals_frame, "se_station_read_empty_slots",
    {"stellar-energy.station-gui-read-empty-slots"}, behavior.read_empty_slots, "read-empty-slots")
  add_checkbox(signals_frame, "se_station_set_requests",
    {"stellar-energy.station-gui-set-requests"}, behavior.set_requests, "set-requests")
  add_checkbox(signals_frame, "se_station_send_to_platform",
    {"stellar-energy.station-gui-send-to-platform"}, behavior.send_to_platform, "send-to-platform")
  add_checkbox(signals_frame, "se_station_read_damage",
    {"stellar-energy.station-gui-read-damage"}, behavior.read_damage_taken, "read-damage")

  local signal_flow = signals_frame.add{type = "flow", direction = "horizontal"}
  add_label(signal_flow, "se_station_empty_slots_signal_label",
    {"stellar-energy.station-gui-empty-slots-signal"})
  signal_flow.add{
    type = "choose-elem-button",
    name = "se_station_empty_slots_signal",
    elem_type = "signal",
    signal = behavior.empty_slots_signal,
    tags = {se_action = "empty-slots-signal"}
  }

  local damage_flow = signals_frame.add{type = "flow", direction = "horizontal"}
  add_label(damage_flow, "se_station_damage_signal_label",
    {"stellar-energy.station-gui-damage-signal"})
  damage_flow.add{
    type = "choose-elem-button",
    name = "se_station_damage_signal",
    elem_type = "signal",
    signal = behavior.damage_taken_signal,
    tags = {se_action = "damage-signal"}
  }
end

local function destroy_circuit_frame(player)
  local frame = player.gui.screen[CIRCUIT_FRAME_NAME]
  if valid(frame) then frame.destroy() end
end

local function open_circuit_frame(player, hub, main_frame)
  destroy_circuit_frame(player)

  local frame = player.gui.screen.add{
    type = "frame",
    name = CIRCUIT_FRAME_NAME,
    direction = "vertical",
    style = "entity_frame"
  }
  frame.style.minimal_width = 380
  frame.style.maximal_height = 700

  local titlebar = frame.add{type = "flow", direction = "horizontal"}
  titlebar.drag_target = frame
  titlebar.add{
    type = "label",
    caption = {"stellar-energy.station-gui-circuit"},
    style = "frame_title"
  }.ignored_by_interaction = true
  titlebar.add{type = "empty-widget"}.style.horizontally_stretchable = true
  titlebar.add{
    type = "sprite-button",
    name = "se_station_circuit_close",
    sprite = "utility/close",
    style = "frame_action_button",
    tags = {se_action = "close-circuit"}
  }

  local content = frame.add{
    type = "scroll-pane",
    name = "se_station_circuit_scroll",
    direction = "vertical"
  }
  content.style.maximal_height = 660
  build_circuit(content, hub)

  -- Keep the circuit window beside the main window without changing player.opened.
  -- This lets both windows remain visible and independently interactive.
  if valid(main_frame) then
    local location = main_frame.location
    if location then
      frame.location = {x = location.x + 1000, y = location.y}
    else
      frame.auto_center = true
    end
  else
    frame.auto_center = true
  end
  return frame
end

local function build_construction_header(parent, hub)
  local toolbar = parent.add{type = "flow", direction = "horizontal"}
  toolbar.style.vertical_align = "center"
  add_checkbox(toolbar, "se_station_request_construction",
    {"stellar-energy.station-gui-request-construction"},
    hub.request_missing_construction_materials, "request-construction")
  toolbar.add{type = "empty-widget"}.style.horizontally_stretchable = true
  toolbar.add{
    type = "sprite-button",
    name = "se_station_toggle_logic",
    sprite = "utility/logistic_network",
    tooltip = {"stellar-energy.station-gui-circuit"},
    style = "tool_button",
    tags = {se_action = "toggle-logic"}
  }
end

local function build_construction_requests(parent)
  local frame = parent.add{
    type = "frame",
    name = "se_station_construction_requests_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-construction-requests"},
    style = "inside_shallow_frame"
  }
  frame.style.padding = 8
  frame.style.minimal_height = 54
  add_label(frame, "se_station_construction_requests_info",
    {"stellar-energy.station-gui-construction-requests-info"})
end

local function draw(player, hub)
  destroy_frame(player)

  local root = player.gui.screen.add{
    type = "flow",
    name = FRAME_NAME,
    direction = "horizontal"
  }
  root.auto_center = true
  root.style.horizontal_spacing = 8

  local frame = root.add{
    type = "frame",
    name = MAIN_FRAME_NAME,
    direction = "vertical",
    caption = "",
    style = "entity_frame"
  }
  frame.style.minimal_width = 1080
  frame.style.maximal_height = 760

  local titlebar = frame.add{type = "flow", direction = "horizontal"}
  titlebar.drag_target = frame
  titlebar.add{
    type = "label",
    caption = {"stellar-energy.station-gui-title"},
    style = "frame_title"
  }.ignored_by_interaction = true
  titlebar.add{type = "empty-widget"}.style.horizontally_stretchable = true
  titlebar.add{
    type = "sprite-button",
    name = "se_station_gui_close",
    sprite = "utility/close",
    style = "frame_action_button",
    tags = {se_action = "close"}
  }

  local content = frame.add{type = "flow", direction = "horizontal"}
  content.style.horizontal_spacing = 10

  local left = content.add{type = "frame", direction = "vertical", style = "inside_shallow_frame"}
  left.style.width = 500
  left.style.height = 680
  left.style.padding = 8
  add_label(left, "se_station_inventory_title",
    {"stellar-energy.station-gui-station-inventory"})
  local hub_inventory = hub.get_inventory(HUB_INVENTORY)
  if valid(hub_inventory) then
    local hub_widget = left.add{
      type = "inventory",
      name = "se_station_hub_inventory",
      slots_per_row = 10
    }
    hub_widget.inventory = hub_inventory
  end

  local right = content.add{type = "flow", direction = "vertical"}
  right.style.width = 540
  right.style.vertical_spacing = 8
  build_construction_header(right, hub)
  build_construction_requests(right)

  local requests_holder = right.add{type = "flow", direction = "vertical"}
  requests_holder.style.height = 390
  requests_holder.style.vertically_stretchable = true
  build_requests(requests_holder, hub)

  local trash_inventory = hub.get_inventory(HUB_TRASH_INVENTORY)
  if valid(trash_inventory) then
    local trash_frame = right.add{
      type = "frame",
      name = "se_station_hub_trash_frame",
      direction = "vertical",
      caption = {"stellar-energy.station-gui-drop-slots"},
      style = "inside_shallow_frame"
    }
    local trash_widget = trash_frame.add{
      type = "inventory",
      name = "se_station_hub_trash_inventory",
      slots_per_row = 10
    }
    trash_widget.inventory = trash_inventory
  end

  local logic_frame = root.add{
    type = "frame",
    name = LOGIC_FRAME_NAME,
    direction = "vertical",
    caption = "",
    style = "entity_frame"
  }
  logic_frame.style.width = 360
  logic_frame.style.maximal_height = 760
  logic_frame.visible = false

  local logic_titlebar = logic_frame.add{type = "flow", direction = "horizontal"}
  logic_titlebar.drag_target = logic_frame
  logic_titlebar.add{
    type = "label",
    caption = {"stellar-energy.station-gui-circuit"},
    style = "frame_title"
  }.ignored_by_interaction = true
  logic_titlebar.add{type = "empty-widget"}.style.horizontally_stretchable = true
  logic_titlebar.add{
    type = "sprite-button",
    name = "se_station_toggle_logic_close",
    sprite = "utility/close",
    style = "frame_action_button",
    tags = {se_action = "toggle-logic"}
  }
  build_circuit(logic_frame, hub)

  return root, frame
end

local function find_section(hub, section_index)
  local point = get_requester(hub)
  if not valid(point) then return nil end
  return point.get_section(section_index)
end

local function update_request_slot(hub, element, event)
  local tags = element.tags
  local section = find_section(hub, tags.section_index)
  if not valid(section) or not section.is_manual then return end

  local slot_index = tags.slot_index
  local current = section.get_slot(slot_index) or {}
  local item_value = item_value_from_filter(current)
  local amount = current.min or 0
  local minimum_delivery = current.minimum_delivery_count or 0
  local max_amount = current.max
  local import_from = current.import_from

  if tags.se_action == "request-item" then
    local selected = element.elem_value
    if not selected then
      section.clear_slot(slot_index)
      local amount_element = element.parent["se_station_request_amount_" .. tags.section_index .. "_" .. slot_index]
      local minimum_element = element.parent["se_station_request_minimum_" .. tags.section_index .. "_" .. slot_index]
      if valid(amount_element) then amount_element.text = "0" end
      if valid(minimum_element) then minimum_element.text = "0" end
      return
    end
    item_value = {
      name = selected.name or selected,
      quality = selected.quality
    }
    local amount_element = element.parent["se_station_request_amount_" .. tags.section_index .. "_" .. slot_index]
    local minimum_element = element.parent["se_station_request_minimum_" .. tags.section_index .. "_" .. slot_index]
    if valid(amount_element) then amount_element.text = tostring(amount) end
    if valid(minimum_element) then minimum_element.text = tostring(minimum_delivery) end
  elseif tags.se_action == "request-amount" then
    amount = math.max(0, math.floor(tonumber(element.text) or 0))
  elseif tags.se_action == "request-minimum" then
    minimum_delivery = math.max(0, math.floor(tonumber(element.text) or 0))
  elseif tags.se_action == "request-import" then
    import_from = element.elem_value
  end

  if not item_value then
    if tags.se_action ~= "request-item" then return end
    section.clear_slot(slot_index)
    return
  end

  section.set_slot(slot_index, {
    value = {
      type = "item",
      name = item_value.name,
      quality = item_value.quality,
      comparator = item_value.comparator
    },
    min = amount,
    max = max_amount,
    minimum_delivery_count = minimum_delivery,
    import_from = import_from
  })
end

local function update_network_selection(behavior, direction, color, checked)
  local property = direction == "input" and "input_networks" or "output_networks"
  local selection = behavior[property] or {red = true, green = true}
  selection[color] = checked
  behavior[property] = selection
end

local function handle_checkbox(event)
  local element = event.element
  if not valid(element) then return end
  local action = element.tags and element.tags.se_action
  if not action then return end

  local hub = get_hub(event.player_index)
  if not valid(hub) then return end
  local checked = element.state == true

  if action == "request-construction" then
    hub.request_missing_construction_materials = checked
  elseif action == "section-active" then
    local section = find_section(hub, element.tags.section_index)
    if valid(section) and section.is_manual then section.active = checked end
  else
    local behavior = hub.get_or_create_control_behavior()
    if not valid(behavior) then return end

    if action == "input-red" then
      update_network_selection(behavior, "input", "red", checked)
    elseif action == "input-green" then
      update_network_selection(behavior, "input", "green", checked)
    elseif action == "output-red" then
      update_network_selection(behavior, "output", "red", checked)
    elseif action == "output-green" then
      update_network_selection(behavior, "output", "green", checked)
    elseif action == "read-contents" then
      behavior.read_contents = checked
    elseif action == "read-empty-slots" then
      behavior.read_empty_slots = checked
    elseif action == "set-requests" then
      behavior.set_requests = checked
    elseif action == "send-to-platform" then
      behavior.send_to_platform = checked
    elseif action == "read-damage" then
      behavior.read_damage_taken = checked
    end
  end
end

local function handle_element_changed(event)
  local element = event.element
  if not valid(element) then return end
  local action = element.tags and element.tags.se_action
  local hub = get_hub(event.player_index)
  if not valid(hub) then return end

  if action == "request-item" or action == "request-amount"
      or action == "request-minimum" or action == "request-import" then
    update_request_slot(hub, element, event)
    return
  end

  local behavior = hub.get_or_create_control_behavior()
  if not valid(behavior) then return end
  if action == "empty-slots-signal" then
    behavior.empty_slots_signal = element.elem_value
  elseif action == "damage-signal" then
    behavior.damage_taken_signal = element.elem_value
  end
end

local function handle_text_changed(event)
  local element = event.element
  if not valid(element) then return end
  local action = element.tags and element.tags.se_action
  if action == "section-group" then
    local hub = get_hub(event.player_index)
    local section = valid(hub) and find_section(hub, element.tags.section_index)
    if valid(section) and section.is_manual then section.group = element.text end
    return
  elseif action == "section-multiplier" then
    local hub = get_hub(event.player_index)
    local section = valid(hub) and find_section(hub, element.tags.section_index)
    local multiplier = tonumber(element.text)
    if valid(section) and section.is_manual and multiplier and multiplier >= 0 then
      section.multiplier = multiplier
    end
    return
  end

  if action ~= "request-amount" and action ~= "request-minimum" then return end
  local hub = get_hub(event.player_index)
  if valid(hub) then update_request_slot(hub, element, event) end
end

function M.matches(entity)
  return valid(entity) and entity.name == CORE_NAME
end

function M.open(player, hub)
  if not (valid(player) and M.matches(hub)) then return nil end

  player.opened = nil
  destroy_frame(player)
  destroy_circuit_frame(player)

  storage.stellar_energy_station_gui = storage.stellar_energy_station_gui or {}
  storage.stellar_energy_station_gui[player.index] = {hub = hub}

  local root, main_frame = draw(player, hub)
  storage.stellar_energy_station_gui[player.index] = {hub = hub, root = root, logic_open = false}
  if valid(main_frame) then player.opened = main_frame end
  return root
end

function M.handle_opened(event)
  local player = game.get_player(event.player_index)
  if not valid(player) then return false end

  if event.element and valid(event.element) and event.element.name == FRAME_NAME then
    return true
  end

  if not M.matches(event.entity) then return false end
  M.open(player, event.entity)
  return true
end

function M.on_gui_closed(event)
  local element = event.element
  if not valid(element) then return false end

  local player = game.get_player(event.player_index)
  if element.name == CIRCUIT_FRAME_NAME then
    if valid(player) then destroy_circuit_frame(player) end
    return true
  end

  if element.name ~= FRAME_NAME then return false end
  if valid(player) then
    destroy_frame(player)
    destroy_circuit_frame(player)
  end
  if storage.stellar_energy_station_gui then
    storage.stellar_energy_station_gui[event.player_index] = nil
  end
  return true
end

function M.on_gui_click(event)
  local element = event.element
  if not valid(element) then return false end
  local action = element.tags and element.tags.se_action
  if not action then return false end

  local player = game.get_player(event.player_index)
  local hub = get_hub(event.player_index)
  if action == "close" then
    if valid(player) then
      player.opened = nil
      destroy_frame(player)
    end
    if storage.stellar_energy_station_gui then
      storage.stellar_energy_station_gui[event.player_index] = nil
    end
    return true
  end

  if action == "toggle-logic" then
    local state = get_state(event.player_index)
    local root = state and state.root
    local logic_frame = valid(root) and root[LOGIC_FRAME_NAME]
    if valid(logic_frame) then
      state.logic_open = not state.logic_open
      logic_frame.visible = state.logic_open
      if valid(player) then player.opened = root[MAIN_FRAME_NAME] end
    end
    return true
  end

  if not valid(hub) then return true end
  local point = get_requester(hub)

  if action == "toggle-circuit" then
    if not valid(player) then return true end
    local circuit_frame = player.gui.screen[CIRCUIT_FRAME_NAME]
    if valid(circuit_frame) then
      circuit_frame.destroy()
    else
      local main_frame = player.gui.screen[FRAME_NAME]
      open_circuit_frame(player, hub, main_frame)
    end
    return true
  elseif action == "add-section" then
    if valid(point) then
      local circuit_was_open = valid(player.gui.screen[CIRCUIT_FRAME_NAME])
      M.open(player, hub)
      if circuit_was_open then
        open_circuit_frame(player, hub, player.gui.screen[FRAME_NAME])
      end
    end
    return true
  elseif action == "remove-section" then
    if valid(point) then
      local circuit_was_open = valid(player.gui.screen[CIRCUIT_FRAME_NAME])
      point.remove_section(element.tags.section_index)
      local state = get_state(event.player_index)
      local keep_logic_open = state and state.logic_open == true
      M.open(player, hub)
      if keep_logic_open then
        local new_state = get_state(event.player_index)
        local root = new_state and new_state.root
        local logic = valid(root) and root[LOGIC_FRAME_NAME]
        if valid(logic) then logic.visible = true; new_state.logic_open = true end
      end
      if circuit_was_open then
        open_circuit_frame(player, hub, player.gui.screen[FRAME_NAME])
      end
    end
    return true
  end

  return false
end

function M.register()
  storage.stellar_energy_station_gui = storage.stellar_energy_station_gui or {}

  script.on_event(defines.events.on_gui_checked_state_changed, handle_checkbox)
  script.on_event(defines.events.on_gui_elem_changed, handle_element_changed)
  script.on_event(defines.events.on_gui_text_changed, handle_text_changed)
end

return M
