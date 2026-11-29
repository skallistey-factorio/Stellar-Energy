local GeneratorData = {}

-- Get current output from entity
function GeneratorData.get_current_output(entity)
  return entity.energy_generated_last_tick or 0
end

-- Get max power output from prototype
function GeneratorData.get_max_power_output(prototype)
  return prototype.get_max_power_output and prototype.get_max_power_output()
end

-- Get fluid usage per tick (steam consumption) from prototype
function GeneratorData.get_fluid_usage_per_tick(prototype)
  return prototype.get_fluid_usage_per_tick and prototype.get_fluid_usage_per_tick()
end

-- Get effectivity from prototype
function GeneratorData.get_effectivity(prototype)
  return prototype.effectivity or 1
end

-- Get max input temperature from prototype
function GeneratorData.get_max_input_temperature(prototype)
  return prototype.maximum_input_temperature or 500
end

-- Get current fluid temperature from entity
function GeneratorData.get_fluid_temperature(entity)
  local fluid = entity.get_fluid(1)
  return fluid and fluid.temperature or 0
end

return GeneratorData