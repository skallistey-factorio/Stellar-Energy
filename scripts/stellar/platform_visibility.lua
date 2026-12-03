-- ============================================================
-- STELLAR ENERGY - SPACE PLATFORM VISIBILITY
-- Factorio 2.1 + Space Age
-- ============================================================
-- Keep undocked platforms parked at Stellar Orbit visible. Platforms that
-- are actually transferred into a station berth are hidden by the docking
-- transfer layer; ordinary waiting platforms remain visible.
-- ============================================================

local M = {}
local STELLAR_ORBIT_NAME = "stellar-orbit"

local function is_actively_docked(platform)
  local state = storage.stellar_energy_docking
  local docks = state and state.docks
  return docks and docks[platform.index] ~= nil
end

local function expose_platform(platform)
  if not platform or not platform.valid or is_actively_docked(platform) then
    return
  end

  local location = platform.space_location
  if not location or location.name ~= STELLAR_ORBIT_NAME then
    return
  end

  platform.hidden = false
  local surface = platform.surface
  if surface and surface.valid then
    platform.force.set_surface_hidden(surface, false)
  end
end

function M.refresh_all()
  for _, force in pairs(game.forces) do
    for _, platform in pairs(force.platforms) do
      expose_platform(platform)
    end
  end
end

function M.register()
  script.on_event(defines.events.on_space_platform_changed_state, function(event)
    expose_platform(event.platform)
  end)
end

return M
