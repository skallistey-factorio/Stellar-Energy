-- STELLAR ENERGY - CUSTOM STELLAR STATION HUB GUI
-- Replaces only the GUI of stellar-station-core-hub.
-- Ordinary Space Age platform hubs keep the native Factorio GUI.

local M = {}
local station_builder = require("scripts.stellar.station_builder")

local CORE_NAME = "stellar-station-core-hub"
local FRAME_NAME = "stellar-energy-station-hub-gui"
local MAIN_FRAME_NAME = "stellar-energy-station-hub-main"
local LOGIC_FRAME_NAME = "stellar-energy-station-hub-logic"
local HUB_INVENTORY = defines.inventory.hub_main
local HUB_TRASH_INVENTORY = defines.inventory.hub_trash
local REQUESTER_POINT = defines.logistic_member_index.space_platform_hub_requester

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

local REQUEST_COLUMNS = 10
local MIN_REQUEST_ROWS = 2

local function get_section_visible_slots(section)
  local highest_index = 0
  for index, filter in pairs(section.filters or {}) do
    if type(index) == "number" and filter then
      highest_index = math.max(highest_index, index)
    end
  end

  -- Two rows are visible initially. One spare row is always kept after
  -- the last occupied slot; the grid expands as more slots are used.
  local required_rows = highest_index > 0
    and (math.floor((highest_index - 1) / REQUEST_COLUMNS) + 1) or 0
  return math.max(MIN_REQUEST_ROWS, required_rows + 1) * REQUEST_COLUMNS
end

local function get_filter_at(section, slot_index)
  local ok, filter = pcall(function()
    return section.get_slot(slot_index)
  end)
  if ok then return filter end
  return nil
end

local function get_construction_section(point)
  if not valid(point) then return nil end
  local section_type = defines.logistic_section_type
    and defines.logistic_section_type.request_missing_materials_controlled
  if section_type == nil then return nil end

  for _, section in pairs(point.sections) do
    if valid(section) and section.type == section_type then
      return section
    end
  end
  return nil
end

local function build_construction_requests(parent, hub)
  local frame = parent.add{
    type = "frame",
    name = "se_station_construction_requests_frame",
    direction = "vertical",
    caption = {"stellar-energy.station-gui-construction-requests"},
    style = "inside_shallow_frame"
  }
  frame.style.padding = 8

  local section = get_construction_section(get_requester(hub))
  local visible_slots = section and get_section_visible_slots(section)
    or MIN_REQUEST_ROWS * REQUEST_COLUMNS

  local scroll = frame.add{
    type = "scroll-pane",
    name = "se_station_construction_requests_scroll",
    direction = "vertical"
  }
  scroll.style.maximal_height = 112
  scroll.style.minimal_width = 500

  local grid = scroll.add{
    type = "table",
    name = "se_station_construction_requests_grid",
    column_count = REQUEST_COLUMNS
  }
  grid.style.horizontal_spacing = 2
  grid.style.vertical_spacing = 2

  for slot_index = 1, visible_slots do
    local filter = section and get_filter_at(section, slot_index) or nil
    local item_value = item_value_from_filter(filter)
    local amount = filter and filter.min or nil
    local slot = grid.add{
      type = "sprite-button",
      name = "se_station_construction_slot_" .. slot_index,
      sprite = item_value and item_value.name and ("item." .. item_value.name) or nil,
      style = "slot_button",
      number = amount and amount > 0 and amount or nil,
      quality = item_value and item_value.quality or nil,
      enabled = false
    }
    slot.style.width = 40
    slot.style.height = 40
    if item_value then
      slot.tooltip = {"", {"item-name." .. item_value.name}}
    end
  end
end

local function build_manual_section_grid(parent, section)
  local scroll = parent.add{
    type = "scroll-pane",
    name = "se_station_request_scroll_" .. section.index,
    direction = "vertical"
  }
  scroll.style.maximal_height = 120
  scroll.style.minimal_width = 500

  local visible_slots = get_section_visible_slots(section)
  local grid = scroll.add{
    type = "table",
    name = "se_station_request_grid_" .. section.index,
    column_count = REQUEST_COLUMNS
  }
  grid.style.horizontal_spacing = 2
  grid.style.vertical_spacing = 2

  for slot_index = 1, visible_slots do
    local filter = get_filter_at(section, slot_index) or {}
    local item_value = item_value_from_filter(filter)
    local amount = filter.min or 0

    if item_value and item_value.name then
      local slot = grid.add{
        type = "sprite-button",
        name = "se_station_request_slot_" .. section.index .. "_" .. slot_index,
        sprite = "item." .. item_value.name,
        style = "slot_button",
        number = amount > 0 and amount or nil,
        quality = item_value.quality,
        mouse_button_filter = {"left", "right", "middle"},
        tooltip = {
          "",
          {"item-name." .. item_value.name},
          {"stellar-energy.station-gui-request-slot-tooltip"}
        },
        tags = {
          se_action = "request-slot-adjust",
          section_index = section.index,
          slot_index = slot_index
        }
      }
      slot.style.width = 40
      slot.style.height = 40
    else
      local selector = grid.add{
        type = "choose-elem-button",
        name = "se_station_request_item_" .. section.index .. "_" .. slot_index,
        elem_type = "item-with-quality",
        style = "slot_button",
        tags = {
          se_action = "request-item",
          section_index = section.index,
          slot_index = slot_index
        }
      }
      selector.style.width = 40
      selector.style.height = 40
    end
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
  section_frame.style.padding = 4

  local point = get_requester(hub)
  if not valid(point) then
    add_label(section_frame, "se_station_requests_unavailable",
      {"stellar-energy.station-gui-requests-unavailable"})
    return
  end

  local toolbar = section_frame.add{type = "flow", direction = "horizontal"}
  toolbar.add{
    type = "button",
    name = "se_station_add_request_section",
    caption = {"stellar-energy.station-gui-add-section"},
    tags = {se_action = "add-section"}
  }

  local sections = get_sections(hub)
  if #sections == 0 then
    add_label(section_frame, "se_station_no_request_sections",
      {"stellar-energy.station-gui-no-sections"})
    return
  end

  local groups_scroll = section_frame.add{
    type = "scroll-pane",
    name = "se_station_request_groups_scroll",
    direction = "vertical"
  }
  groups_scroll.style.maximal_height = 350
  groups_scroll.style.minimal_width = 520

  for _, section in ipairs(sections) do
    local group_frame = groups_scroll.add{
      type = "frame",
      name = "se_station_request_section_" .. section.index,
      direction = "vertical",
      style = "inside_shallow_frame"
    }
    group_frame.style.padding = 4

    local section_toolbar = group_frame.add{type = "flow", direction = "horizontal"}
    section_toolbar.style.vertical_align = "center"
    section_toolbar.add{
      type = "checkbox",
      name = "se_station_section_active_" .. section.index,
      caption = "",
      state = section.active,
      tags = {se_action = "section-active", section_index = section.index}
    }

    local group_label = section_toolbar.add{
      type = "label",
      name = "se_station_section_group_label_" .. section.index,
      caption = type(section.group) == "string" and section.group ~= "" and section.group
        or {"stellar-energy.station-gui-unnamed-group"}
    }
    group_label.style.width = 170

    local group_name = section_toolbar.add{
      type = "textfield",
      name = "se_station_section_group_" .. section.index,
      text = section.group or "",
      visible = false,
      lose_focus_on_confirm = true,
      tags = {se_action = "section-group", section_index = section.index}
    }
    group_name.style.width = 170

    section_toolbar.add{
      type = "button",
      name = "se_station_edit_group_" .. section.index,
      caption = "✎",
      style = "tool_button",
      tooltip = {"stellar-energy.station-gui-rename-section"},
      tags = {se_action = "edit-group-name", section_index = section.index}
    }

    local multiplier = section_toolbar.add{
      type = "textfield",
      name = "se_station_section_multiplier_" .. section.index,
      text = tostring(section.multiplier or 1),
      numeric = true,
      allow_decimal = true,
      tags = {se_action = "section-multiplier", section_index = section.index}
    }
    multiplier.style.width = 48

    section_toolbar.add{
      type = "sprite-button",
      name = "se_station_remove_section_" .. section.index,
      sprite = "utility/trash",
      style = "tool_button",
      tooltip = {"stellar-energy.station-gui-remove-section"},
      tags = {se_action = "remove-section", section_index = section.index}
    }

    build_manual_section_grid(group_frame, section)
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
    sprite = "utility/logistic_network_panel_white",
    tooltip = {"stellar-energy.station-gui-circuit"},
    style = "tool_button",
    tags = {se_action = "toggle-logic"}
  }
  toolbar.add{
    type = "sprite-button",
    name = "se_station_delete",
    sprite = "utility/trash",
    tooltip = {"stellar-energy.station-gui-delete"},
    style = "tool_button",
    tags = {se_action = "station-delete-request"}
  }
end


local function draw(player, hub)
  destroy_frame(player)

  local root = player.gui.screen.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "horizontal",
    style = "invisible_frame"
  }
  root.auto_center = true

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
  titlebar.drag_target = root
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

  local delete_confirmation = right.add{
    type = "flow",
    name = "se_station_delete_confirmation",
    direction = "horizontal",
    visible = false
  }
  delete_confirmation.style.vertical_align = "center"
  add_label(delete_confirmation, "se_station_delete_warning",
    {"stellar-energy.station-gui-delete-warning"})
  delete_confirmation.add{
    type = "button",
    name = "se_station_delete_confirm",
    caption = {"stellar-energy.station-gui-delete-confirm"},
    style = "red_button",
    tags = {se_action = "station-delete-confirm"}
  }
  delete_confirmation.add{
    type = "button",
    name = "se_station_delete_cancel",
    caption = {"stellar-energy.station-gui-delete-cancel"},
    tags = {se_action = "station-delete-cancel"}
  }

  build_construction_requests(right, hub)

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
    caption = {"stellar-energy.station-gui-circuit"},
    style = "entity_frame"
  }
  logic_frame.style.width = 420
  logic_frame.style.maximal_height = 760
  logic_frame.visible = false
  build_circuit(logic_frame, hub)

  return root, frame
end

local function find_section(hub, section_index)
  local point = get_requester(hub)
  if not valid(point) then return nil end
  return point.get_section(section_index)
end

local function update_request_slot(hub, element)
  local tags = element.tags
  local section = find_section(hub, tags.section_index)
  if not valid(section) or not section.is_manual then return end

  local slot_index = tags.slot_index
  local selected = element.elem_value
  if not selected then
    section.clear_slot(slot_index)
    return
  end

  local item_name = selected.name or selected
  local current = section.get_slot(slot_index) or {}
  local amount = current.min or 0
  if amount <= 0 then
    local item_prototype = prototypes.item[item_name]
    amount = item_prototype and item_prototype.stack_size or 1
  end

  section.set_slot(slot_index, {
    value = {
      type = "item",
      name = item_name,
      quality = selected.quality or "normal",
      comparator = selected.comparator
    },
    min = amount,
    max = current.max,
    minimum_delivery_count = current.minimum_delivery_count,
    import_from = current.import_from,
    request_from = current.request_from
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

local refresh_station_gui

local function adjust_request_slot(hub, event)
  local element = event.element
  local tags = element.tags or {}
  local section = find_section(hub, tags.section_index)
  if not valid(section) or not section.is_manual then return end

  local slot_index = tags.slot_index
  local current = section.get_slot(slot_index) or {}
  local item_value = item_value_from_filter(current)
  if not item_value or not item_value.name then return end

  if event.button == defines.mouse_button_type.middle or event.alt then
    section.clear_slot(slot_index)
    refresh_station_gui(event.player_index, hub)
    return
  end

  local prototype = prototypes.item[item_value.name]
  local step = event.shift and 1 or (prototype and prototype.stack_size or 1)
  if event.control then step = step * 10 end

  local amount = current.min or 0
  if event.button == defines.mouse_button_type.left then
    amount = amount + step
  elseif event.button == defines.mouse_button_type.right then
    amount = math.max(0, amount - step)
  else
    return
  end

  local maximum = current.max
  if maximum and amount > maximum then
    maximum = amount
  end

  section.set_slot(slot_index, {
    value = {
      type = "item",
      name = item_value.name,
      quality = item_value.quality,
      comparator = item_value.comparator
    },
    min = amount,
    max = maximum,
    minimum_delivery_count = current.minimum_delivery_count,
    import_from = current.import_from,
    request_from = current.request_from
  })

  element.number = amount > 0 and amount or nil
end

refresh_station_gui = function(player_index, hub)
  local player = game.get_player(player_index)
  if not valid(player) or not valid(hub) then return end
  local old_state = get_state(player_index)
  local keep_logic_open = old_state and old_state.logic_open == true

  M.open(player, hub)

  if keep_logic_open then
    local state = get_state(player_index)
    local root = state and state.root
    local logic_frame = valid(root) and root[LOGIC_FRAME_NAME]
    if valid(logic_frame) then
      logic_frame.visible = true
      state.logic_open = true
    end
  end
end

local function handle_element_changed(event)
  local element = event.element
  if not valid(element) then return end
  local action = element.tags and element.tags.se_action
  local hub = get_hub(event.player_index)
  if not valid(hub) then return end

  if action == "request-item" then
    update_request_slot(hub, element)
    -- Rebuild the selected cell as a native sprite-button so the game can
    -- render its item count and quality overlays.
    refresh_station_gui(event.player_index, hub)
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
    if valid(section) and section.is_manual then
      section.group = element.text
    end
    local label = element.parent["se_station_section_group_label_" .. element.tags.section_index]
    if valid(label) then
      label.caption = element.text ~= "" and element.text
        or {"stellar-energy.station-gui-unnamed-group"}
    end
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

end

function M.matches(entity)
  return valid(entity) and entity.name == CORE_NAME
end

function M.open(player, hub)
  if not (valid(player) and M.matches(hub)) then return nil end

  player.opened = nil
  destroy_frame(player)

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

  -- The main frame is player.opened. The logic panel is a sibling in the same
  -- root flow and does not own player.opened, so closing it never closes the GUI.
  if element.name ~= MAIN_FRAME_NAME and element.name ~= FRAME_NAME then
    return false
  end

  local player = game.get_player(event.player_index)
  if valid(player) then destroy_frame(player) end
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

  if action == "edit-group-name" then
    local parent = element.parent
    local group_index = element.tags.section_index
    local field = parent["se_station_section_group_" .. group_index]
    local label = parent["se_station_section_group_label_" .. group_index]
    if valid(field) and valid(label) then
      field.visible = true
      label.visible = false
      field.focus()
    end
    return true
  end

  if action == "request-slot-adjust" then
    if valid(hub) then adjust_request_slot(hub, event) end
    return true
  end

  if action == "toggle-logic" then
    local state = get_state(event.player_index)
    local root = state and state.root
    local logic_frame = valid(root) and root[LOGIC_FRAME_NAME]
    if valid(logic_frame) then
      state.logic_open = not state.logic_open
      logic_frame.visible = state.logic_open
      if valid(player) then
        local main_frame = root[MAIN_FRAME_NAME]
        if valid(main_frame) then player.opened = main_frame end
      end
    end
    return true
  end

  if action == "station-delete-request" or action == "station-delete-cancel" then
    local state = get_state(event.player_index)
    local root = state and state.root
    local main = valid(root) and root[MAIN_FRAME_NAME]
    local content = valid(main) and main.children[2]
    local right = valid(content) and content.children[2]
    local panel = valid(right) and right["se_station_delete_confirmation"]
    if valid(panel) then panel.visible = action == "station-delete-request" end
    return true
  end

  if action == "station-delete-confirm" then
    if not valid(hub) then return true end
    local platform = get_platform(hub)
    local ok, message = station_builder.delete_station(platform)
    if valid(player) then
      if ok then
        player.opened = nil
        destroy_frame(player)
        if storage.stellar_energy_station_gui then
          storage.stellar_energy_station_gui[event.player_index] = nil
        end
        player.print({"stellar-energy.station-delete-scheduled"})
      else
        player.print(message or {"stellar-energy.station-delete-failed"})
        local state = get_state(event.player_index)
        local root = state and state.root
        local main = valid(root) and root[MAIN_FRAME_NAME]
        local content = valid(main) and main.children[2]
        local right = valid(content) and content.children[2]
        local panel = valid(right) and right["se_station_delete_confirmation"]
        if valid(panel) then panel.visible = false end
      end
    end
    return true
  end

  if not valid(hub) then return true end
  local point = get_requester(hub)

  if action == "add-section" or action == "remove-section" then
    if not valid(point) then return true end

    local state = get_state(event.player_index)
    local keep_logic_open = state and state.logic_open == true

    if action == "add-section" then
      point.add_section()
    else
      point.remove_section(element.tags.section_index)
    end

    M.open(player, hub)

    if keep_logic_open then
      local new_state = get_state(event.player_index)
      local root = new_state and new_state.root
      local logic_frame = valid(root) and root[LOGIC_FRAME_NAME]
      if valid(logic_frame) then
        logic_frame.visible = true
        new_state.logic_open = true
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
  script.on_event(defines.events.on_gui_confirmed, function(event)
    local element = event.element
    if not valid(element) then return end
    local action = element.tags and element.tags.se_action
    if action ~= "section-group" then return end

    local index = element.tags.section_index
    local label = element.parent["se_station_section_group_label_" .. index]
    if valid(label) then
      label.visible = true
      element.visible = false
    end
  end)
end

return M
