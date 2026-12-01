local Utils = {}
local balance = require("config.balance")

local function level_name(name, entity)
  local suffix = entity.name:match("(mk[1-4])$")
  if suffix and name:find("mk1", 1, true) then
    return (name:gsub("mk1", suffix))
  end
  return name
end

function Utils.format_amount(value)
  return string.format("%.1f", tonumber(value) or 0)
end

function Utils.format_temperature(value)
  if type(value) ~= "number" then return "-" end
  return string.format("%.0f °C", value)
end

-- Formats a Factorio energy string for display by inserting a space
-- between the number and the unit, e.g. "25MW" -> "25 MW".
function Utils.format_power_text(text)
  if type(text) ~= "string" then return "-" end
  return (text:gsub("([%d%.])([a-zA-Z])", "%1 %2"))
end

function Utils.format_watts(watts)
  if type(watts) ~= "number" then return "-" end
  local abs = math.abs(watts)
  if abs >= 1000000000 then
    return string.format("%.2f GW", watts / 1000000000)
  elseif abs >= 1000000 then
    return string.format("%.2f MW", watts / 1000000)
  elseif abs >= 1000 then
    return string.format("%.2f kW", watts / 1000)
  end
  return string.format("%.0f W", watts)
end

function Utils.format_energy_per_tick(energy)
  if type(energy) ~= "number" then return "-" end
  return Utils.format_watts(energy * 60)
end

function Utils.format_flow(value)
  if type(value) ~= "number" then return "-" end
  return string.format("%.2f units/s", value * 60)
end

function Utils.prototype_filter_name(fluid_box_prototype)
  if not fluid_box_prototype then return nil end
  local ok, name = pcall(function()
    return fluid_box_prototype.filter and fluid_box_prototype.filter.name
  end)
  if ok then return name end
  return nil
end

function Utils.fluid_index(entity, expected, fallback, max_rows)
  max_rows = max_rows or 8
  for index = 1, max_rows do
    local ok, prototype = pcall(function()
      return entity.get_fluid_box_prototype(index)
    end)
    if ok and prototype then
      if Utils.prototype_filter_name(prototype) == expected then
        return index
      end
      if type(prototype) == "table" then
        for _, merged in pairs(prototype) do
          if Utils.prototype_filter_name(merged) == expected then
            return index
          end
        end
      end
    end
  end
  return fallback
end

function Utils.fluid_data(entity, index)
  local fluid
  local fluid_ok, fluid_result = pcall(function()
    return entity.get_fluid(index)
  end)
  if fluid_ok then fluid = fluid_result end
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

function Utils.set_progress(bar, amount, capacity, color)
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

function Utils.call_prototype_number(prototype, method_name)
  local ok, value = pcall(function()
    local method = prototype[method_name]
    if type(method) ~= "function" then return nil end
    return method()
  end)
  if ok and type(value) == "number" then return value end
  return nil
end

function Utils.status_caption(entity)
  if not (entity and entity.valid) then
    return {"stellar-energy.gui-unknown"}
  end
  local statuses = defines.entity_status or {}
  local status = entity.status
  local lookup = {
    {key = "stellar-energy.gui-working", value = statuses.working},
    {key = "stellar-energy.gui-no-power", value = statuses.no_power},
    {key = "stellar-energy.gui-no-fuel", value = statuses.no_fuel},
    {key = "stellar-energy.gui-no-fuel", value = statuses.item_ingredient_shortage},
    {key = "stellar-energy.gui-no-input", value = statuses.no_input_fluid},
    {key = "stellar-energy.gui-no-output", value = statuses.no_output_fluid},
    {key = "stellar-energy.gui-no-output", value = statuses.full_output},
    {key = "stellar-energy.gui-no-output", value = statuses.waiting_for_space_in_destination},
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

function Utils.expected_fuel(entity)
  local suffix = entity.name:match("(mk[1-4])$") or "mk1"
  return "stellar-plasma-fuel-" .. suffix
end

function Utils.reason_caption(entity, config)
  local is_hard_reactor_core = entity and entity.name
    and entity.name:match("^stellar%-plasma%-reactor%-core%-mk[1-4]$") ~= nil

  if balance.mode == "hard" and is_hard_reactor_core then
    local suffix = entity.name:match("(mk[1-4])$")
    if entity.status == defines.entity_status.working then
      return {"stellar-energy.gui-ready"}
    end
    if entity.status == defines.entity_status.fluid_ingredient_shortage and suffix then
      return {"stellar-energy.gui-missing", {"fluid-name.stellar-plasma-cold-" .. suffix}}
    end
    if entity.status == defines.entity_status.item_ingredient_shortage and suffix then
      return {"stellar-energy.gui-missing", {"item-name.stellar-plasma-fuel-" .. suffix}}
    end
    return Utils.status_caption(entity)
  end

  for _, spec in ipairs(config.fluid_specs) do
    if spec.section == "input" then
      local expected = Utils.level_name(spec.name, entity)
      local actual_index = Utils.fluid_index(entity, expected, 1)
      local fluid, amount = Utils.fluid_data(entity, actual_index)

      if not fluid or amount <= 0 then
        return {"stellar-energy.gui-missing", {"fluid-name." .. expected}}
      end
    end
  end

  return {"stellar-energy.gui-ready"}
end

Utils.level_name = level_name

return Utils