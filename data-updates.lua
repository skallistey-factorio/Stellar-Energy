-- Patch vanilla assembling-machine-3 so the empty plasma fuel cell recipe
-- (category stellar-energy-assembly-3) can be crafted there exclusively.
local am3 = data.raw["assembling-machine"]["assembling-machine-3"]
if not am3 then
  error("Stellar Energy: base prototype 'assembling-machine-3' not found in data.raw")
end

local category = "stellar-energy-assembly-3"
local found = false
for _, existing in ipairs(am3.crafting_categories) do
  if existing == category then
    found = true
    break
  end
end
if not found then
  table.insert(am3.crafting_categories, category)
end


-- Make the test star-orbit destination available with the standard Space Age
-- platform technology. This keeps the prototype out of the route planner until
-- the player has unlocked space-platform construction.
local platform_technology = data.raw["technology"] and data.raw["technology"]["space-platform"]
if not platform_technology then
  error("Stellar Energy: required Space Age technology 'space-platform' was not found")
end

platform_technology.effects = platform_technology.effects or {}

local stellar_orbit_unlocked = false
for _, effect in ipairs(platform_technology.effects) do
  if effect.type == "unlock-space-location" and effect.space_location == "stellar-orbit" then
    stellar_orbit_unlocked = true
    break
  end
end

if not stellar_orbit_unlocked then
  table.insert(platform_technology.effects, {
    type = "unlock-space-location",
    space_location = "stellar-orbit",
    use_icon_overlay_constant = true
  })
end

-- The station kit is a physical construction item that must be delivered to
-- Stellar Orbit aboard an ordinary Space Age platform.
local station_recipe_unlocked = false
for _, effect in ipairs(platform_technology.effects) do
  if effect.type == "unlock-recipe" and effect.recipe == "stellar-station-construction-kit" then
    station_recipe_unlocked = true
    break
  end
end

if not station_recipe_unlocked then
  table.insert(platform_technology.effects, {
    type = "unlock-recipe",
    recipe = "stellar-station-construction-kit"
  })
end
