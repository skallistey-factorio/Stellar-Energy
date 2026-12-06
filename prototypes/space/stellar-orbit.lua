-- ============================================================
-- STELLAR ENERGY - STELLAR ORBIT (STAGE 1)
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- This is a platform-only destination close to the central star.
-- It is intentionally a space-location, not a planet: no planetary
-- surface or map generation is created here.
--
-- The default space-map origin is the central star at {0, 0}.
-- The origin field is intentionally omitted to retain compatibility
-- with the mod's current Factorio 2.1.7 minimum dependency.
--
-- This stage only establishes the destination and its travel route.
-- The permanent station, hub-less construction, docking/merging,
-- stellar-light collection and beam transmission are later stages.
-- ============================================================

data:extend({
  {
    type = "space-location",
    name = "stellar-orbit",

    icon = "__space-age__/graphics/technology/space-platform.png",
    icon_size = 256,
    starmap_icon = "__space-age__/graphics/technology/space-platform.png",
    starmap_icon_size = 256,

    order = "a[stellar-orbit]",
    subgroup = "planets",

    -- Place this destination inside the innermost vanilla planetary orbit.
    distance = 5,
    orientation = 0.45,
    magnitude = 1.0,
    label_orientation = 0.15,
    parked_platforms_orientation = 0.45,

    -- Neutral travel modifier for this first route prototype.
    gravity_pull = 0,

    -- Keep the destination as a real stop, not a fly-through location.
    fly_condition = false,
    auto_save_on_first_trip = true,

    -- No asteroid field in the first test. This keeps the test focused
    -- on route discovery, arrival and the platform's stop behavior.
    asteroid_spawn_influence = 0
  },
  {
    type = "space-connection",
    name = "nauvis-stellar-orbit",
    subgroup = "planet-connections",
    order = "z[stellar-orbit]",

    from = "nauvis",
    to = "stellar-orbit",
    length = 10000,

    -- Asteroid-free test corridor. Asteroid balance can be designed later.
    asteroid_spawn_definitions = {}
  },
  {
    type = "space-connection",
    name = "vulcanus-stellar-orbit",
    subgroup = "planet-connections",
    order = "z[stellar-orbit]-a",

    from = "vulcanus",
    to = "stellar-orbit",
    length = 10000,

    -- Direct reference route used for starlight transmission loss calculations.
    asteroid_spawn_definitions = {}
  }
})
