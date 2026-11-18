local gui = {}

local FRAME_NAME = "stellar-energy-plasma-status"
local UPDATE_INTERVAL = 15
local MAX_FLUID_ROWS = 4

local FLUID_COLORS = {
  hot = {r = 0.25, g = 0.9, b = 1.0},
  cold = {r = 0.22, g = 0.35, b = 0.85},
  water = {r = 0.2, g = 0.55, b = 1.0},
  steam = {r = 0.85, g = 0.95, b = 1.0}
}

local function tracked_kind(entity)
  if not (entity and entity.valid) then return nil end
  if entity.type == "fusion-reactor" and entity.name:match("^stellar%-plasma%-reactor%-mk[1-4]$") then
    return "reactor"
  end
  if entity.type == "boiler" and entity.name:match("^stellar%-plasma%-heater%-mk[1-4]$") then
    return "heater"
  end
  if entity.type == "generator" and entity.name:match("^stellar%-plasma%-turbine%-mk[1-4]$") then
    return "turbine"
  end
  return nil
end

local function fluid_specs(kind)
  if kind == "reactor" then
    return {
      {name = "stellar-plasma-cold-mk1", label = "stellar-energy.gui-cold-plasma", section = "input", color = FLUID_COLORS.cold},
      {name = "stellar-plasma-hot-mk1", label = "stellar-energy.gui-hot-plasma", section = "output", color = FLUID_COLORS.hot}
    }
  elseif kind == "heater" then
    return {
      {name = "stellar-plasma-hot-mk1", label = "stellar-energy.gui-hot-plasma", section = "input", color = FLUID_COLORS.hot},
      {name = "water", label = "stellar-energy.gui-water", section = "input", color = FLUID_COLORS.water},
      {name = "stellar-plasma-cold-mk1", label = "stellar-energy.gui-cold-plasma", section = "output", color = FLUID_COLORS.cold},
      {name = "steam", label = "stellar-energy.gui-steam", section = "output", color = FLUID_COLORS.steam}
    }
  end
  return {
    {name = "steam", label = "stellar-energy.gui-steam", section = "input", color = FLUID_COLORS.steam}
  }
end

local function level_name(name, entity)
  local suffix = entity.name:match("(mk[1-4])$")
  if suffix and name:find("mk1", 1, true) then
    return name:gsub("mk1", suffix)
  end
  return name
end

local function format_amount(value)
  return string.format("%.1f", value or 0)
end

local function format_temperature(value)
  if not value then return "-" end
  return string.format("%.0f °C", value)
end

local function format_power(value)
  if type(value) == "string" then return value end
  if type(value) ~= "number" then return "-" end
  local watts = value * 60
  if math.abs(watts) >= 1000000000 then return string.format("%.2f GW", watts / 1000000000) end
  if math.abs(watts) >= 1000000 then return string.format("%.2f MW", watts / 1000000) end
  if math.abs(watts) >= 1000 then return string.format("%.2f kW", watts / 1000) end
  return string.format("%.0f W", watts)
end

local function format_flow(value)
  if type(value) ~= "number" then return "-" end
  return string.format("%.2f units/s", value * 60)
end

local function fluid_index(entity, expected, fallback)
  for index = 1, MAX_FLUID_ROWS do
    local ok, prototype = pcall(function() return entity.get_fluid_box_prototype(index) end)
    if ok and prototype then
      if prototype.filter and prototype.filter.name == expected then
        return index
      end
      if type(prototype) == "table" then
        for _, merged in pairs(prototype) do
          if merged and merged.filter and merged.filter.name == expected then
            return index
          end
        end
      end
    end
  end
  return fallback
end

local function fluid_data(entity, index)
  local fluid
  local ok = pcall(function() fluid = entity.fluidbox[index] end)
  if not ok then fluid = nil end
  local amount = fluid and fluid.amount or 0
  local capacity = 0
  local capacity_ok, result = pcall(function() return entity.get_fluid_capacity(index) end)
  if capacity_ok and type(result) == "number" then capacity = result end
  return fluid, amount, capacity
end

local function set_progress(bar, amount, capacity, color)
  if not (bar and bar.valid) then return end
  local value = 0
  if capacity and capacity > 0 then
    value = math.max(0, math.min(1, amount / capacity))
  end
  bar.value = value
  pcall(function() bar.style.color = color end)
end

local function status_caption(entity)
  if not entity.valid then return {"stellar-energy.gui-unknown"} end
  local statuses = defines.entity_status or {}
  local status = entity.status
  local lookup = {
    {key = "stellar-energy.gui-working", value = statuses.working},
    {key = "stellar-energy.gui-no-power", value = statuses.no_power},
    {key = "stellar-energy.gui-no-fuel", value = statuses.no_fuel},
    {key = "stellar-energy.gui-no-input", value = statuses.no_input_fluid},
    {key = "stellar-energy.gui-no-output", value = statuses.no_output_fluid},
    {key = "stellar-energy.gui-disabled", value = statuses.disabled},
    {key = "stellar-energy.gui-inactive", value = statuses.inactive},
    {key = "stellar-energy.gui-no-input", value = statuses.fluid_ingredient_shortage}
  }
  for _, item in ipairs(lookup) do
    if item.value and status == item.value then return {item.key} end
  end
  if entity.active == false then return {"stellar-energy.gui-inactive"} end
  return {"stellar-energy.gui-unknown"}
end

local function reason_caption(entity, kind)
  for index, spec in ipairs(fluid_specs(kind)) do
    local expected = level_name(spec.name, entity)
    local actual_index = fluid_index(entity, expected, index)
    local fluid, amount = fluid_data(entity, actual_index)
    if not fluid or amount <= 0 then
      return {"stellar-energy.gui-missing", {"fluid-name." .. expected}}
    end
  end
  return {"stellar-energy.gui-ready"}
end

local function set_caption(frame, name, caption)
  local element = frame[name]
  if element and element.valid then element.caption = caption end
end

local function update_fluids(frame, entity, kind)
  local specs = fluid_specs(kind)
  for index = 1, MAX_FLUID_ROWS do
    local row = frame["se_fluid_row_" .. index]
    local spec = specs[index]
    if spec then
      if row and row.valid then row.visible = true end
      local sprite = row and row["se_fluid_sprite_" .. index]
      local label = row and row["se_fluid_label_" .. index]
      local info = row and row["se_fluid_info_" .. index]
      local bar = row and row["se_fluid_bar_" .. index]
      local expected = level_name(spec.name, entity)
      local actual_index = fluid_index(entity, expected, index)
      local fluid, amount, capacity = fluid_data(entity, actual_index)
      if sprite and sprite.valid then sprite.sprite = "fluid/" .. expected end
      if label and label.valid then label.caption = {spec.label} end
      if info and info.valid then
        local actual = fluid and {"fluid-name." .. fluid.name} or {"stellar-energy.gui-empty"}
        local temperature = fluid and format_temperature(fluid.temperature) or "-"
        info.caption = {"stellar-energy.gui-fluid-info", actual, format_amount(amount), format_amount(capacity), temperature}
      end
      set_progress(bar, amount, capacity, spec.color)
    elseif row and row.valid then
      row.visible = false
    end
  end
end

local function expected_fuel(entity)
  local suffix = entity.name:match("(mk[1-4])$") or "mk1"
  return "stellar-plasma-fuel-" .. suffix
end


local function update_fuel(frame, entity)
  local fuel_name = nil
  local amount = 0
  local capacity = 0
  local burning_name = nil

  local ok, inventory = pcall(function()
    return entity.get_fuel_inventory()
  end)

  if ok and inventory and inventory.valid then
    for name, count in pairs(inventory.get_contents()) do
      fuel_name = name
      amount = count
      break
    end

    local size_ok, size = pcall(function()
      return inventory.get_size()
    end)

    if size_ok and type(size) == "number" then
      local stack_size = 1

      if fuel_name then
        local item = prototypes.item[fuel_name]
        if item then
          stack_size = item.stack_size
        end
      end

      capacity = size * stack_size
    end
  end

  -- Получаем имя горящего топлива.
  if entity.burner and entity.burner.currently_burning then
    local burning = entity.burner.currently_burning
    if type(burning) == "userdata" then
      burning_name = burning.name
    elseif type(burning) == "string" then
      burning_name = burning
    end
  end

  if burning_name then
    fuel_name = burning_name
  end

  local sprite = frame.se_fuel_sprite
  if sprite and sprite.valid then
    if type(fuel_name) == "string" and prototypes.item[fuel_name] then
      sprite.sprite = "item/" .. fuel_name
      sprite.visible = true
    else
      sprite.visible = false
    end
  end

  if type(fuel_name) == "string" then
    set_caption(frame, "se_fuel_info", {
      "stellar-energy.gui-fuel-entry",
      {"item-name." .. fuel_name},
      amount,
      format_amount(capacity)
    })
  else
    set_caption(frame, "se_fuel_info", {
      "stellar-energy.gui-fuel-entry",
      "-",
      amount,
      format_amount(capacity)
    })
  end

  set_progress(
    frame.se_fuel_bar,
    amount,
    capacity,
    {r = 0.25, g = 0.9, b = 1.0}
  )

  if burning_name then
    set_caption(frame, "se_fuel_burning", {
      "stellar-energy.gui-fuel-burning",
      {"item-name." .. burning_name}
    })
  else
    set_caption(frame, "se_fuel_burning", "")
  end
end


local function update_power(frame, entity, kind)
  local prototype = entity.prototype
  if kind == "turbine" then
    set_caption(frame, "se_power", {"stellar-energy.gui-current-output", format_power(entity.energy_generated_last_tick)})
    set_caption(frame, "se_power_max", {"stellar-energy.gui-maximum-output", format_power(prototype.max_power_output)})
    set_caption(frame, "se_flow", {"stellar-energy.gui-maximum-steam-flow", format_flow(prototype.fluid_usage_per_tick)})
  elseif kind == "reactor" then
    local reactor_power = {
        ["stellar-plasma-reactor-mk1"] = "25 MW",
        ["stellar-plasma-reactor-mk2"] = "100 MW",
        ["stellar-plasma-reactor-mk3"] = "250 MW",
        ["stellar-plasma-reactor-mk4"] = "500 MW"
    }

    set_caption(frame, "se_power", {
        "stellar-energy.gui-power-input",
        format_power(reactor_power[entity.name])
    })
    set_caption(frame, "se_power_max", "")
    set_caption(frame, "se_flow", "")
  else
    set_caption(frame, "se_power", {"stellar-energy.gui-thermal-load", format_power(prototype.energy_consumption)})
    set_caption(frame, "se_power_max", "")
    set_caption(frame, "se_flow", "")
  end
end

local function draw(player, entity, kind)
  local old = player.gui.left[FRAME_NAME]
  if old and old.valid then old.destroy() end
  local frame = player.gui.left.add{
    type = "frame",
    name = FRAME_NAME,
    direction = "vertical",
    caption = {"stellar-energy.gui-title"}
  }
  frame.style.width = 430
  frame.add{type = "label", name = "se_entity_info", caption = entity.localised_name}
  frame.add{type = "label", name = "se_status", caption = ""}
  frame.add{type = "label", name = "se_reason", caption = ""}
  frame.add{type = "line", direction = "horizontal"}

  local last_section
  for index, spec in ipairs(fluid_specs(kind)) do
    if spec.section ~= last_section then
      frame.add{type = "label", name = "se_section_" .. spec.section, caption = {"stellar-energy.gui-" .. spec.section .. "-resources"}, style = "bold_label"}
      last_section = spec.section
    end
    local row = frame.add{type = "flow", name = "se_fluid_row_" .. index, direction = "horizontal"}
    row.add{type = "sprite", name = "se_fluid_sprite_" .. index, sprite = "fluid/" .. level_name(spec.name, entity)}
    row.add{type = "label", name = "se_fluid_label_" .. index, caption = "", style = "bold_label"}
    row.add{type = "progressbar", name = "se_fluid_bar_" .. index, value = 0}
    row.add{type = "label", name = "se_fluid_info_" .. index, caption = ""}
  end

  frame.add{type = "line", direction = "horizontal"}
  frame.add{type = "label", name = "se_fuel_heading", caption = {"stellar-energy.gui-fuel"}, style = "bold_label"}
  frame.add{type = "sprite", name = "se_fuel_sprite", sprite = "item/" .. expected_fuel(entity)}
  frame.add{type = "label", name = "se_fuel_info", caption = ""}
  frame.add{type = "progressbar", name = "se_fuel_bar", value = 0}
  frame.add{type = "label", name = "se_fuel_burning", caption = ""}
  frame.add{type = "label", name = "se_power", caption = ""}
  frame.add{type = "label", name = "se_power_max", caption = ""}
  frame.add{type = "label", name = "se_flow", caption = ""}

  update_fluids(frame, entity, kind)
  set_caption(frame, "se_status", {"stellar-energy.gui-status", status_caption(entity)})
  set_caption(frame, "se_reason", {"stellar-energy.gui-reason", reason_caption(entity, kind)})
  update_fuel(frame, entity)
  update_power(frame, entity, kind)
end

local function refresh_player(player_index)
  local state = storage.stellar_energy_gui and storage.stellar_energy_gui[player_index]
  if not state then return end
  local player = game.get_player(player_index)
  if not player or not player.valid then
    storage.stellar_energy_gui[player_index] = nil
    return
  end
  local entity = state.entity
  local kind = tracked_kind(entity)
  local frame = player.gui.left[FRAME_NAME]
  if not kind or not frame or not frame.valid then
    if frame and frame.valid then frame.destroy() end
    storage.stellar_energy_gui[player_index] = nil
    return
  end
  set_caption(frame, "se_entity_info", entity.localised_name)
  set_caption(frame, "se_status", {"stellar-energy.gui-status", status_caption(entity)})
  set_caption(frame, "se_reason", {"stellar-energy.gui-reason", reason_caption(entity, kind)})
  update_fluids(frame, entity, kind)
  update_fuel(frame, entity)
  update_power(frame, entity, kind)
end

function gui.register()
  script.on_event(defines.events.on_gui_opened, function(event)
    local player = game.get_player(event.player_index)
    if not player then return end
    local old = player.gui.left[FRAME_NAME]
    if old and old.valid then old.destroy() end
    storage.stellar_energy_gui[event.player_index] = nil
    local kind = tracked_kind(event.entity)
    if kind then
      storage.stellar_energy_gui[event.player_index] = {entity = event.entity}
      draw(player, event.entity, kind)
    end
  end)
  script.on_event(defines.events.on_gui_closed, function(event)
    local player = game.get_player(event.player_index)
    if not player then return end
    local frame = player.gui.left[FRAME_NAME]
    if frame and frame.valid then frame.destroy() end
    storage.stellar_energy_gui[event.player_index] = nil
  end)
  script.on_event(defines.events.on_tick, function(event)
    if event.tick % UPDATE_INTERVAL ~= 0 then return end
    for player_index in pairs(storage.stellar_energy_gui or {}) do
      refresh_player(player_index)
    end
  end)
end

return gui
