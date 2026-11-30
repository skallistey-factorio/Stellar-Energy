local ReactorData = {}

local balance = require("config.balance")
local Utils = require("scripts.gui.core.utils")

-- Check if reactor is operating (crafting + has fluids + has fuel in input)
function ReactorData.get_reactor_state(entity)
  if not (entity and entity.valid) then
    return false, "unknown"
  end

  local suffix = entity.name:match("(mk[1-4])$")
  if not suffix then
    return false, "unknown-reactor-level"
  end

  -- Check cold plasma in input fluid box.
  local cold_amount = 0
  local ok, contents = pcall(function()
    return entity.get_fluid_contents()
  end)
  if ok and contents then
    cold_amount = contents["stellar-plasma-cold-" .. suffix] or 0
  end

  if cold_amount <= 0 then
    return false, "no-cold-plasma"
  end

  -- Check if entity is crafting (working).
  -- For assembling-machine, status "working" means actively crafting.
  if entity.status ~= defines.entity_status.working then
    return false, "status-" .. tostring(entity.status)
  end

  -- Check if recipe is the reactor process recipe.
  local recipe = entity.get_recipe()
  if not recipe or not recipe.name:match("^stellar%-reactor%-process%-") then
    return false, "no-recipe"
  end

  return true, "working"
end

-- Get reactor power input from the central config.
function ReactorData.get_power_input(entity_name)
  local suffix = tostring(entity_name):match("(mk[1-4])$")
  if not suffix then return "-" end
  local level = balance.reactors[suffix]
  if not level then return "-" end
  return Utils.format_power_text(level.power_input)
end

-- Get max fluid usage per tick from the reactor process recipe.
function ReactorData.get_max_fluid_usage(prototype)
  if not prototype then return nil end

  -- For assembling-machine reactors, fluid usage is defined by the recipe.
  -- Try to find the reactor process recipe for this tier.
  local suffix = prototype.name and prototype.name:match("(mk[1-4])$")
  if not suffix then return nil end

  local recipe_name = "stellar-reactor-process-" .. suffix
  local recipe = prototypes.recipe[recipe_name]
  if recipe and recipe.ingredients then
    for _, ing in ipairs(recipe.ingredients) do
      if ing.type == "fluid" and ing.name == "stellar-plasma-cold-" .. suffix then
        -- Recipe amount is per cycle (15s = 900 ticks at crafting_speed 1)
        local crafting_speed = prototype.crafting_speed or 1
        return (ing.amount / 900) * crafting_speed
      end
    end
  end

  -- Fallback to config
  local tier = balance.tiers[suffix]
  return tier and tier.plasma_usage or nil
end

-- Get target temperature from config (since assembling-machine doesn't have target_temperature)
function ReactorData.get_target_temperature(prototype)
  local suffix = prototype.name and prototype.name:match("(mk[1-4])$")
  if not suffix then return 0 end
  local tier = balance.tiers[suffix]
  return tier and tier.temperature or 0
end

-- Get current temperature - assembling-machine doesn't have temperature,
-- return target temperature as placeholder
function ReactorData.get_temperature(entity)
  local suffix = entity.name and entity.name:match("(mk[1-4])$")
  if not suffix then return 0 end
  local tier = balance.tiers[suffix]
  return tier and tier.temperature or 0
end

-- Get fuel burning state - for assembling-machine, check crafting progress and fuel in input
function ReactorData.get_fuel_burning_state(entity)
  if not (entity and entity.valid) then
    return {
      state = "unknown",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  local suffix = entity.name:match("(mk[1-4])$")
  if not suffix then
    return {
      state = "unknown",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  local recipe = entity.get_recipe()
  if not recipe or not recipe.name:match("^stellar%-reactor%-process%-") then
    return {
      state = "no_recipe",
      burning_name = nil,
      remaining_energy = 0,
      max_energy = 0,
      progress = 0
    }
  end

  -- Get crafting progress (0 to 1)
  local progress = 0
  local progress_ok, prog = pcall(function()
    return entity.crafting_progress
  end)
  if progress_ok and type(prog) == "number" then
    progress = prog
  end

  -- Check for fuel cell in input inventory
  local fuel_name = "stellar-plasma-fuel-" .. suffix
  local fuel_count = 0
  local inv_ok, inv = pcall(function()
    return entity.get_inventory(defines.inventory.assembling_machine_input)
  end)
  if inv_ok and inv then
    fuel_count = inv.get_item_count(fuel_name) or 0
  end

  if fuel_count <= 0 then
    return {
      state = "waiting_fuel",
      burning_name = fuel_name,
      remaining_energy = 0,
      max_energy = 1,
      progress = 0
    }
  end

  -- Fuel is present, show progress
  return {
    state = "burning",
    burning_name = fuel_name,
    remaining_energy = math.floor((1 - progress) * 100),
    max_energy = 100,
    progress = progress
  }
end

return ReactorData