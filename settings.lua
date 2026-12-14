-- Stellar Energy gameplay settings.
--
-- TEMPORARILY: Hard Mode is hidden while its balance is being tested.
-- The Hard Mode implementation and balance values remain in the project;
-- only the player-facing startup option is disabled.
--
-- To restore Hard Mode for the pre-release balance pass:
--   1. Add "hard" back to allowed_values below.
--   2. Update this comment.
--
-- All mode reads continue to go through config.balance.

data:extend({
  {
    type = "bool-setting",
    name = "stellar-energy-maintenance-enabled",
    setting_type = "runtime-global",
    default_value = true,
    order = "se-maintenance-1"
  },
  {
    type = "bool-setting",
    name = "stellar-energy-linear-planet-progression",
    setting_type = "startup",
    default_value = true,
    order = "se-progression-1"
  },
  {
    type = "string-setting",
    name = "stellar-energy-balance-mode",
    setting_type = "startup",
    default_value = "easy",
    allowed_values = { "easy" },
    order = "se-balance-1"
  }
})
