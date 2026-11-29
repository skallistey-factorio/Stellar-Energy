local HeaterData = {}

-- Get thermal load (energy_usage from prototype)
function HeaterData.get_thermal_load(prototype)
  return prototype.energy_usage or 0
end

-- Get plasma consumption from fluid energy source.
-- Boiler exposes fluid usage via prototype.fluid_energy_source_prototype
-- (Factorio 2.1 Runtime API); prototype.energy_source does not exist at runtime.
function HeaterData.get_plasma_usage(prototype)
  local fes = prototype.fluid_energy_source_prototype
  if fes then
    return fes.fluid_usage_per_tick
  end
  return nil
end

-- Get effectivity from fluid energy source runtime object.
function HeaterData.get_effectivity(prototype)
  local fes = prototype.fluid_energy_source_prototype
  if fes and type(fes.effectivity) == "number" then
    return fes.effectivity
  end
  return 1
end

-- Get target temperature from prototype
function HeaterData.get_target_temperature(prototype)
  return prototype.target_temperature or 500
end

-- Get current temperature from entity
function HeaterData.get_temperature(entity)
  return entity.temperature or 0
end

-- Get plasma input temperature range from fluid energy source runtime object.
function HeaterData.get_plasma_input_temperature(prototype)
  local fes = prototype.fluid_energy_source_prototype
  if fes then
    return fes.minimum_input_temperature or 0
  end
  return 0
end

return HeaterData