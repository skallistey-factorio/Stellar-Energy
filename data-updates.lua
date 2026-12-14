-- Patch vanilla assembling-machine-3 so the empty plasma fuel cell recipe
-- (category stellar-energy-assembly-3) can be crafted there exclusively.
local am3 = data.raw["assembling-machine"]["assembling-machine-3"]
if not am3 then error("Stellar Energy: base prototype 'assembling-machine-3' not found in data.raw") end
local category = "stellar-energy-assembly-3"
local found = false
for _, existing in ipairs(am3.crafting_categories) do
  if existing == category then found = true; break end
end
if not found then table.insert(am3.crafting_categories, category) end

-- Make Stellar Orbit available through the standard Space Age platform technology.
local balance = require("config.balance")
local platform_technology_name = balance.starlight_collector_technology
local platform_technology = data.raw["technology"] and data.raw["technology"][platform_technology_name]
if not platform_technology then error("Stellar Energy: required configured technology was not found") end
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
    type = "unlock-space-location", space_location = "stellar-orbit",
    use_icon_overlay_constant = true
  })
end

-- Unlock both stages of the separate-station workflow.
for _, recipe_name in ipairs({"stellar-station-construction-kit", "stellar-station-core", "stellar-station-foundation", "stellar-starlight-collector", "stellar-starlight-processor", "stellar-plasma-converter", "stellar-plasma", "stellar-plasma-generator"}) do
  local unlocked = false
  for _, effect in ipairs(platform_technology.effects) do
    if effect.type == "unlock-recipe" and effect.recipe == recipe_name then unlocked = true; break end
  end
  if not unlocked then
    table.insert(platform_technology.effects, {type = "unlock-recipe", recipe = recipe_name})
  end
end


-- Keep only the intended linear Space Age route network:
-- Stellar Orbit -> Vulcanus -> Nauvis -> Gleba -> Fulgora -> Aquilo
-- -> Solar System Edge -> Shattered Planet.
-- Space connections are bidirectional; each retained prototype provides
-- travel in both directions.
local removed_space_connections = {
  "nauvis-fulgora",
  "vulcanus-gleba",
  "gleba-aquilo"
}
for _, connection_name in ipairs(removed_space_connections) do
  if data.raw["space-connection"] then
    data.raw["space-connection"][connection_name] = nil
  end
end

-- Optionally force the inner-planet discovery order:
-- Vulcanus -> Gleba -> Fulgora.
-- This is a startup setting because technology prerequisites are data-stage
-- prototypes. Turning it off restores the vanilla independent discovery
-- prerequisites; the linear travel routes remain unchanged.
local linear_progression_setting =
  settings.startup["stellar-energy-linear-planet-progression"]

if linear_progression_setting and linear_progression_setting.value then
  local function add_technology_prerequisite(technology_name, prerequisite_name)
    local technology = data.raw["technology"] and data.raw["technology"][technology_name]
    if not technology then
      error("Stellar Energy: required technology '" .. technology_name .. "' was not found")
    end

    technology.prerequisites = technology.prerequisites or {}
    for _, existing in ipairs(technology.prerequisites) do
      if existing == prerequisite_name then
        return
      end
    end

    table.insert(technology.prerequisites, prerequisite_name)
  end

  add_technology_prerequisite("planet-discovery-gleba", "planet-discovery-vulcanus")
  add_technology_prerequisite("planet-discovery-fulgora", "planet-discovery-gleba")
end
