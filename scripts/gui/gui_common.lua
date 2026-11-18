local Common = {}

Common.FRAME_NAME = "stellar-energy-plasma-status"
Common.UPDATE_INTERVAL = 15
Common.MAX_FLUID_ROWS = 4

Common.FLUID_COLORS = {
  hot = {r = 0.25, g = 0.9, b = 1.0},
  cold = {r = 0.22, g = 0.35, b = 0.85},
  water = {r = 0.2, g = 0.55, b = 1.0},
  steam = {r = 0.85, g = 0.95, b = 1.0}
}

local function level_name(name, entity)
  local suffix = entity.name:match("(mk[1-4])$")
  if suffix and name:find("mk1", 1, true) then
    return (name:gsub("mk1", suffix))
  end
  return name
end

local function format_amount(value)
  return string.format("%.1f", tonumber(value) or 0)
end

local function format_temperature(value)
  if type(value) ~= "number" then return "-" end
  return string.format("%.0f °C", value)
end

-- Factorio prototype power values are already watts.
local function format_watts(watts)
  if type(watts) ~= "number" then return "-" end

  if math.abs(watts) >= 1000000000 then
    return string.format("%.2f GW", watts / 1000000000)
  elseif math.abs(watts) >= 1000000 then
    return string.format("%.2f MW", watts / 1000000)
  elseif math.abs(watts) >= 1000 then
    return string.format("%.2f kW", watts / 1000)
  end

  return string.format("%.0f W", watts)
end

-- energy_generated_last_tick is energy produced during one tick.
local function format_energy_per_tick(energy)
  if type(energy) ~= "number" then return "-" end
  return format_watts(energy * 60)
end

local function format_flow(value)
  if type(value) ~= "number" then return "-" end
  return string.format("%.2f units/s", value * 60)
end

local function prototype_filter_name(fluid_box_prototype)
  if not fluid_box_prototype then return nil end

  local ok, name = pcall(function()
    return fluid_box_prototype.filter and fluid_box_prototype.filter.name
  end)

  if ok then return name end
  return nil
end

local function fluid_index(entity, expected, fallback)
  for index = 1, Common.MAX_FLUID_ROWS do
    local ok, prototype = pcall(function()
      return entity.get_fluid_box_prototype(index)
    end)

    if ok and prototype then
      -- Normal fluid boxes return one prototype. Merged fluid boxes can
      -- return an array of prototypes, so support both forms.
      if prototype_filter_name(prototype) == expected then
        return index
      end

      if type(prototype) == "table" then
        for _, merged in pairs(prototype) do
          if prototype_filter_name(merged) == expected then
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
  local fluid_ok, fluid_result = pcall(function()
    return entity.get_fluid(index)
  end)

  if fluid_ok then
    fluid = fluid_result
  end

  local amount = fluid and fluid.amount or 0
  local capacity = 0

  local capacity_ok, capacity_result = pcall(function()
    return entity.get_fluid_capacity(index)
  end)

  if capacity_ok and type(capacity_result) == "number" then
    capacity = capacity_result
  end

  return fluid, amount, capacity
end

local function set_progress(bar, amount, capacity, color)
  if not (bar and bar.valid) then return end

  local value = 0
  if type(capacity) == "number" and capacity > 0 then
    value = math.max(0, math.min(1, (tonumber(amount) or 0) / capacity))
  end

  bar.value = value
  pcall(function()
    bar.style.color = color
  end)
end

local function status_caption(entity)
  if not (entity and entity.valid) then
    return {"stellar-energy.gui-unknown"}
  end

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
    if item.value and status == item.value then
      return {item.key}
    end
  end

  if entity.active == false then
    return {"stellar-energy.gui-inactive"}
  end

  return {"stellar-energy.gui-unknown"}
end

local function set_caption(frame, name, caption)
  local element = frame[name]
  if element and element.valid then
    element.caption = caption
  end
end

local function update_fluids(frame, entity, config)
  for index = 1, Common.MAX_FLUID_ROWS do
    local row = frame["se_fluid_row_" .. index]
    local spec = config.fluid_specs[index]

    if spec then
      if row and row.valid then row.visible = true end

      local sprite = row and row["se_fluid_sprite_" .. index]
      local label = row and row["se_fluid_label_" .. index]
      local info = row and row["se_fluid_info_" .. index]
      local bar = row and row["se_fluid_bar_" .. index]

      local expected = level_name(spec.name, entity)
      local actual_index = fluid_index(entity, expected, index)
      local fluid, amount, capacity = fluid_data(entity, actual_index)

      if sprite and sprite.valid then
        sprite.sprite = "fluid/" .. expected
      end

      if label and label.valid then
        label.caption = {spec.label}
      end

      if info and info.valid then
        local actual = fluid and {"fluid-name." .. fluid.name}
            or {"stellar-energy.gui-empty"}
        local temperature = fluid and format_temperature(fluid.temperature) or "-"

        info.caption = {
          "stellar-energy.gui-fluid-info",
          actual,
          format_amount(amount),
          format_amount(capacity),
          temperature
        }
      end

      set_progress(bar, amount, capacity, spec.color)
    elseif row and row.valid then
      row.visible = false
    end
  end
end

local function reason_caption(entity, config)
  -- Only required inputs determine readiness. Empty output boxes are normal
  -- when the machine has not produced anything yet.
  for _, spec in ipairs(config.fluid_specs) do
    if spec.section == "input" then
      local expected = level_name(spec.name, entity)
      local actual_index = fluid_index(entity, expected, 1)
      local fluid, amount = fluid_data(entity, actual_index)

      if not fluid or amount <= 0 then
        return {"stellar-energy.gui-missing", {"fluid-name." .. expected}}
      end
    end
  end

  return {"stellar-energy.gui-ready"}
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

  local inventory_ok, inventory = pcall(function()
    return entity.get_fuel_inventory()
  end)

  if inventory_ok and inventory and inventory.valid then
    -- Factorio 2.x returns an array of {name, quality, count} records.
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

  -- Burner entities expose the item currently being consumed.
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

local function call_prototype_number(prototype, method_name)
  local ok, value = pcall(function()
    local method = prototype[method_name]
    if type(method) ~= "function" then return nil end
    return method()
  end)

  if ok and type(value) == "number" then
    return value
  end

  return nil
end

local function update_power(frame, entity, config)
  local prototype = entity.prototype

  if config.power_mode == "turbine" then
    local max_output = call_prototype_number(prototype, "get_max_power_output")
    local steam_flow = call_prototype_number(prototype, "get_fluid_usage_per_tick")

    set_caption(frame, "se_power", {
      "stellar-energy.gui-current-output",
      format_energy_per_tick(entity.energy_generated_last_tick)
    })

    set_caption(frame, "se_power_max", {
      "stellar-energy.gui-maximum-output",
      format_watts(max_output)
    })

    set_caption(frame, "se_flow", {
      "stellar-energy.gui-maximum-steam-flow",
      format_flow(steam_flow)
    })

  elseif config.power_mode == "reactor" then
    set_caption(frame, "se_power", {
      "stellar-energy.gui-power-input",
      config.reactor_power[entity.name] or "-"
    })

    set_caption(frame, "se_power_max", "")
    set_caption(frame, "se_flow", "")

  else
    -- LuaEntityPrototype exposes boiler energy consumption as energy_usage,
    -- not energy_consumption.
    set_caption(frame, "se_power", {
      "stellar-energy.gui-thermal-load",
      format_watts(prototype.energy_usage)
    })

    set_caption(frame, "se_power_max", "")
    set_caption(frame, "se_flow", "")
  end
end

function Common.create(config)
  local module = {
    kind = config.kind
  }

  function module.matches(entity)
    if not (entity and entity.valid) then return false end
    return entity.type == config.entity_type
        and entity.name:match(config.name_pattern) ~= nil
  end

  function module.draw(player, entity)
    local old = player.gui.left[Common.FRAME_NAME]
    if old and old.valid then
      old.destroy()
    end

    local frame = player.gui.left.add{
      type = "frame",
      name = Common.FRAME_NAME,
      direction = "vertical",
      caption = {"stellar-energy.gui-title"}
    }

    frame.style.width = 430

    frame.add{
      type = "label",
      name = "se_entity_info",
      caption = entity.localised_name
    }

    frame.add{type = "label", name = "se_status", caption = ""}
    frame.add{type = "label", name = "se_reason", caption = ""}
    frame.add{type = "line", direction = "horizontal"}

    local last_section

    for index, spec in ipairs(config.fluid_specs) do
      if spec.section ~= last_section then
        frame.add{
          type = "label",
          name = "se_section_" .. spec.section,
          caption = {"stellar-energy.gui-" .. spec.section .. "-resources"},
          style = "bold_label"
        }

        last_section = spec.section
      end

      local row = frame.add{
        type = "flow",
        name = "se_fluid_row_" .. index,
        direction = "horizontal"
      }

      row.add{
        type = "sprite",
        name = "se_fluid_sprite_" .. index,
        sprite = "fluid/" .. level_name(spec.name, entity)
      }

      row.add{
        type = "label",
        name = "se_fluid_label_" .. index,
        caption = "",
        style = "bold_label"
      }

      row.add{
        type = "progressbar",
        name = "se_fluid_bar_" .. index,
        value = 0
      }

      row.add{
        type = "label",
        name = "se_fluid_info_" .. index,
        caption = ""
      }
    end

    frame.add{type = "line", direction = "horizontal"}
    frame.add{
      type = "label",
      name = "se_fuel_heading",
      caption = {"stellar-energy.gui-fuel"},
      style = "bold_label"
    }

    frame.add{
      type = "sprite",
      name = "se_fuel_sprite",
      sprite = "item/" .. expected_fuel(entity)
    }

    frame.add{type = "label", name = "se_fuel_info", caption = ""}
    frame.add{type = "progressbar", name = "se_fuel_bar", value = 0}
    frame.add{type = "label", name = "se_fuel_burning", caption = ""}
    frame.add{type = "label", name = "se_power", caption = ""}
    frame.add{type = "label", name = "se_power_max", caption = ""}
    frame.add{type = "label", name = "se_flow", caption = ""}

    update_fluids(frame, entity, config)
    set_caption(frame, "se_status", {
      "stellar-energy.gui-status",
      status_caption(entity)
    })
    set_caption(frame, "se_reason", {
      "stellar-energy.gui-reason",
      reason_caption(entity, config)
    })

    update_fuel(frame, entity)
    update_power(frame, entity, config)
  end

  function module.refresh(player, entity)
    if not module.matches(entity) then return false end

    local frame = player.gui.left[Common.FRAME_NAME]
    if not (frame and frame.valid) then return false end

    set_caption(frame, "se_entity_info", entity.localised_name)
    set_caption(frame, "se_status", {
      "stellar-energy.gui-status",
      status_caption(entity)
    })
    set_caption(frame, "se_reason", {
      "stellar-energy.gui-reason",
      reason_caption(entity, config)
    })

    update_fluids(frame, entity, config)
    update_fuel(frame, entity)
    update_power(frame, entity, config)
    return true
  end

  return module
end

return Common
