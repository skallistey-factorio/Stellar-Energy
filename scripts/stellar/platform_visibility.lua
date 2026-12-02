-- ============================================================
-- STELLAR ENERGY - SPACE PLATFORM VISIBILITY
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- Space Age creates and owns one LuaSurface for each space platform.
-- A platform does not need to be registered as a planet or assigned a
-- second surface. Its "hidden" property controls whether it appears in
-- the remote-view surface list.
--
-- Keep every platform stopped at Stellar Orbit visible to the owning
-- force. This also handles saves where a platform was already parked
-- there before this runtime feature was added.
-- ============================================================

local M = {}

local STELLAR_ORBIT_NAME = "stellar-orbit"

local function expose_platform(platform)
  if not platform or not platform.valid then
    return
  end

  local location = platform.space_location
  if not location or location.name ~= STELLAR_ORBIT_NAME then
    return
  end

  -- This controls the platform entry in the remote-view surface list.
  platform.hidden = false

  -- Also clear the force-level surface visibility flag for the platform's
  -- own surface. These are separate visibility controls.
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
